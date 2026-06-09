//
//  PlanEngine.swift
//  NoriCompanion
//
//  Single source of truth for the day's plan + active Live Activity.
//  In production, plan items are pushed from Nori's backend via APNs;
//  here we hydrate from seed data and use buttons to drive transitions.
//
//  Activity strategy: at most one Live Activity in flight per day. We
//  start it when the "next" item is < 30 min away, transition to .running
//  when its window opens, then end when completed (or when next item's
//  window opens, whichever comes first).
//

import Foundation
import ActivityKit
import Observation

@MainActor
@Observable
final class PlanEngine {
    static let shared = PlanEngine()

    private(set) var plan: [ProtocolItem] = ProtocolItem.demoPlan
    private(set) var metrics: MetricSnapshot = .demo

    private var activeActivity: Activity<ProtocolAttributes>?
    private var activeItemId: String?
    private var ticker: Task<Void, Never>?

    private init() {}

    // MARK: - Computed

    var completedToday: Int { plan.filter { $0.isCompleted }.count }
    var totalToday: Int     { plan.count }
    var nextItem: ProtocolItem? { ProtocolItem.next(in: plan) }

    // MARK: - Actions

    func markCompleted(_ id: String) {
        // Explicit reassignment — @Observable doesn't always propagate
        // mutations to a struct inside an array property.
        guard let i = plan.firstIndex(where: { $0.id == id }) else { return }
        var copy = plan
        copy[i].completedAt = Date()
        plan = copy

        // If this was the active item, end the activity.
        if activeItemId == id {
            endActivity()
        }
        considerStartingActivity()
    }

    func skip(_ id: String) {
        guard let i = plan.firstIndex(where: { $0.id == id }) else { return }
        var copy = plan
        copy[i].completedAt = Date()   // mark as done so it falls off the queue
        plan = copy
        if activeItemId == id { endActivity() }
        considerStartingActivity()
    }

    /// Demo affordance — simulates "fast forward to next item" so users can
    /// watch the upcoming → running → completed transition without waiting.
    func simulateImminentNext() {
        guard let next = nextItem else { return }
        guard let i = plan.firstIndex(where: { $0.id == next.id }) else { return }
        var copy = plan
        // Rebuild item with scheduledAt = 30s from now so the Live Activity has
        // a visible countdown that transitions to .running within the demo window.
        let updated = ProtocolItem(
            id: next.id,
            kind: next.kind,
            title: next.title,
            detail: next.detail,
            scheduledAt: Date().addingTimeInterval(30),
            durationMin: max(1, next.durationMin),
            completedAt: nil
        )
        copy[i] = updated
        plan = copy
        startActivity(for: updated)
    }

    func considerStartingActivity() {
        guard activeItemId == nil else { return }
        guard let next = nextItem else { return }
        // Only start if the window opens within 30 minutes.
        guard next.minutesUntilStart <= 30 else { return }
        startActivity(for: next)
    }

    // MARK: - Live Activity lifecycle

    private func startActivity(for item: ProtocolItem) {
        endActivity()
        let attrs = ProtocolAttributes(protocolId: item.id)
        let state = makeState(for: item)
        do {
            let content = ActivityContent(state: state, staleDate: nil)
            activeActivity = try Activity.request(
                attributes: attrs, content: content, pushType: nil)
            activeItemId = item.id
            startTicker()
        } catch {
            print("[Plan] activity request: \(error)")
        }
    }

    private func updateActivity() {
        guard let a = activeActivity,
              let id = activeItemId,
              let item = plan.first(where: { $0.id == id }) else { return }
        let state = makeState(for: item)
        // If item has completed naturally (window ended past scheduled+duration AND not completed),
        // end the activity to keep state honest.
        if Date() > item.endsAt.addingTimeInterval(60), !item.isCompleted {
            endActivity()
            return
        }
        Task {
            await a.update(ActivityContent(state: state, staleDate: nil))
        }
    }

    private func endActivity() {
        ticker?.cancel(); ticker = nil
        guard let a = activeActivity else { return }
        Task { await a.end(a.content, dismissalPolicy: .immediate) }
        activeActivity = nil
        activeItemId = nil
    }

    private func startTicker() {
        ticker?.cancel()
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                await MainActor.run { self?.updateActivity() }
            }
        }
    }

    private func makeState(for item: ProtocolItem) -> ProtocolAttributes.ContentState {
        let now = Date()
        let phase: ProtocolPhase
        let untilStart: Int
        let remaining: Int

        if now < item.scheduledAt {
            phase = .upcoming
            untilStart = Int(item.scheduledAt.timeIntervalSince(now))
            remaining = item.durationMin * 60
        } else if now <= item.endsAt {
            phase = .running
            untilStart = 0
            remaining = Int(item.endsAt.timeIntervalSince(now))
        } else {
            phase = .completedJustNow
            untilStart = 0
            remaining = 0
        }
        return ProtocolAttributes.ContentState(
            phase: phase,
            protocolKind: item.kind.rawValue,
            title: item.title,
            detail: item.detail,
            secondsUntilStart: untilStart,
            secondsRemaining: remaining,
            recoveryScore: metrics.recoveryScore
        )
    }
}
