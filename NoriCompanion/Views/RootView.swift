//
//  RootView.swift
//  NoriCompanion
//
//  Single-screen daily plan. Glanceable, low-tap. The thesis: a daily
//  protocol app is only retentive if the plan is visible without opening
//  the app — so the in-app UI mirrors what the Widget + Live Activity
//  surface, and the user can complete an item in one tap.
//

import SwiftUI

struct RootView: View {
    @Environment(PlanEngine.self) private var engine
    @State private var tick: Date = Date()
    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                demoIntro
                heroBlock
                metricsStrip
                planList
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(LinearGradient(
            colors: [Color(red: 0.06, green: 0.10, blue: 0.18),
                     Color(red: 0.09, green: 0.14, blue: 0.24)],
            startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .onReceive(timer) { d in tick = d }
        .onAppear { engine.considerStartingActivity() }
    }

    // MARK: - Demo intro

    private var demoIntro: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "info.circle.fill").foregroundStyle(.mint)
                Text("Demo: Nori daily-plan glance layer")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
            }
            Text("Tap \"Skip wait\" on any upcoming item to fire a 30-second Live Activity countdown — lock the phone to see it in the Dynamic Island. Mark items complete with one tap. The widget + Live Activity surface what the in-app screen shows, so the daily plan is visible everywhere on iOS without opening the app.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
        }
        .padding(14)
        .background(Color.mint.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Hero block (next protocol)

    private var heroBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let next = engine.nextItem {
                HStack(spacing: 6) {
                    Image(systemName: next.kind.iconName)
                        .foregroundStyle(next.kind.tint)
                    Text("NEXT").font(.caption.weight(.heavy)).tracking(2)
                        .foregroundStyle(.white.opacity(0.55))
                }
                Text(next.title).font(.title.bold()).foregroundStyle(.white)
                Text(next.detail).font(.subheadline).foregroundStyle(.white.opacity(0.7))
                HStack(spacing: 8) {
                    Image(systemName: "clock")
                    Text(nextLabel(for: next))
                }
                .font(.subheadline.monospacedDigit().bold())
                .foregroundStyle(next.kind.tint)
                Button {
                    engine.simulateImminentNext()
                } label: {
                    Label("Skip wait & fire Live Activity", systemImage: "bolt.fill")
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(next.kind.tint, in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .font(.subheadline.weight(.semibold))
            } else {
                Text("All done for today.")
                    .font(.title.bold()).foregroundStyle(.white)
                Text("Recovery is at \(engine.metrics.recoveryScore). Tomorrow's plan generates at 5 AM.")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
    }

    private func nextLabel(for item: ProtocolItem) -> String {
        let m = item.minutesUntilStart
        if m == 0 { return "open now" }
        if m < 60 { return "in \(m) min" }
        return "in \(m / 60)h \(m % 60)m"
    }

    // MARK: - Metrics strip

    private var metricsStrip: some View {
        HStack(spacing: 10) {
            metricTile(label: "Recovery", value: "\(engine.metrics.recoveryScore)",
                       sub: "of 100", tint: recoveryColor(engine.metrics.recoveryScore))
            metricTile(label: "HRV", value: "\(engine.metrics.hrvMs)",
                       sub: "ms", tint: .mint)
            metricTile(label: "Sleep", value: String(format: "%.1f", engine.metrics.sleepHours),
                       sub: "h", tint: .purple)
            metricTile(label: "RHR", value: "\(engine.metrics.restingHR)",
                       sub: "bpm", tint: .pink)
        }
    }

    private func metricTile(label: String, value: String, sub: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.caption2.weight(.heavy)).tracking(1.5)
                .foregroundStyle(.white.opacity(0.55))
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value).font(.title2.monospacedDigit().bold()).foregroundStyle(tint)
                Text(sub).font(.caption.monospacedDigit()).foregroundStyle(.white.opacity(0.5))
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
    }

    private func recoveryColor(_ s: Int) -> Color {
        switch s {
        case 0..<40:  return .red
        case 40..<65: return .orange
        case 65..<85: return .green
        default:      return .mint
        }
    }

    // MARK: - Plan list

    private var planList: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Today's plan").font(.headline).foregroundStyle(.white)
                Spacer()
                Text("\(engine.completedToday) of \(engine.totalToday)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.6))
            }
            ForEach(engine.plan) { item in
                planRow(item)
            }
        }
    }

    private func planRow(_ item: ProtocolItem) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(item.kind.tint.opacity(item.isCompleted ? 0.15 : 0.25))
                    .frame(width: 38, height: 38)
                Image(systemName: item.kind.iconName)
                    .foregroundStyle(item.kind.tint)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(item.isCompleted ? .white.opacity(0.5) : .white)
                    .strikethrough(item.isCompleted)
                Text(item.detail)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
                Text(timeLabel(item))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.45))
            }
            Spacer()
            if !item.isCompleted {
                Button {
                    engine.markCompleted(item.id)
                } label: {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                        .padding(6)
                        .foregroundStyle(.white)
                        .background(item.kind.tint, in: Circle())
                }
                .buttonStyle(.plain)
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.green)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
    }

    private func timeLabel(_ item: ProtocolItem) -> String {
        let f = item.scheduledAt.formatted(date: .omitted, time: .shortened)
        if item.isCompleted, let done = item.completedAt {
            return "Scheduled \(f) · done \(done.formatted(date: .omitted, time: .shortened))"
        }
        return "Scheduled \(f)"
    }
}
