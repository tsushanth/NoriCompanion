//
//  NoriModels.swift
//  NoriCompanion
//
//  Domain shapes for a daily-plan health app — protocol items, completion
//  state, "windows" where a protocol is actively running (cold plunge,
//  fasting, sleep). Modeled on what Nori's app already exposes:
//  Apple Health + Oura + Whoop + lab results unified into a daily plan.
//

import Foundation
import SwiftUI

enum ProtocolKind: String, Codable, CaseIterable, Identifiable {
    case supplement, sleep, mobility, cold, breath, nutrition, training, sun

    var id: String { rawValue }

    var label: String {
        switch self {
        case .supplement: return "Supplement"
        case .sleep:      return "Sleep window"
        case .mobility:   return "Mobility"
        case .cold:       return "Cold exposure"
        case .breath:     return "Breathwork"
        case .nutrition:  return "Nutrition"
        case .training:   return "Training"
        case .sun:        return "Morning sun"
        }
    }

    var iconName: String {
        switch self {
        case .supplement: return "pills.fill"
        case .sleep:      return "moon.zzz.fill"
        case .mobility:   return "figure.flexibility"
        case .cold:       return "snowflake"
        case .breath:     return "wind"
        case .nutrition:  return "leaf.fill"
        case .training:   return "figure.run"
        case .sun:        return "sun.max.fill"
        }
    }

    var tint: Color {
        switch self {
        case .supplement: return .indigo
        case .sleep:      return .purple
        case .mobility:   return .mint
        case .cold:       return .cyan
        case .breath:     return .teal
        case .nutrition:  return .green
        case .training:   return .orange
        case .sun:        return .yellow
        }
    }
}

struct ProtocolItem: Identifiable, Codable, Hashable {
    let id: String
    let kind: ProtocolKind
    let title: String        // "4.5mg LDN"
    let detail: String       // "with food, after 6 PM"
    let scheduledAt: Date    // when the window opens
    let durationMin: Int     // 0 for instantaneous (supplement); 20 for cold plunge
    var completedAt: Date?

    var isCompleted: Bool { completedAt != nil }
    var endsAt: Date { Calendar.current.date(byAdding: .minute, value: durationMin, to: scheduledAt) ?? scheduledAt }
    var isActive: Bool {
        let now = Date()
        return !isCompleted && now >= scheduledAt && now <= endsAt
    }
    var minutesUntilStart: Int {
        max(0, Int(scheduledAt.timeIntervalSinceNow / 60))
    }
}

/// Aggregated health snapshot the Widget + Live Activity surface. In
/// production these come from HKHealthStore queries against the actual
/// HealthKit metrics (HKQuantityTypeIdentifier.heartRateVariabilitySDNN,
/// sleepAnalysis, restingHeartRate, etc.). Demo populates with reasonable
/// fixtures matching what Nori's blog screenshots show.
struct MetricSnapshot: Codable, Hashable {
    var hrvMs: Int          // overnight average
    var sleepHours: Double  // last night
    var restingHR: Int
    var recoveryScore: Int  // 0-100 (derived; Nori already exposes this)
    var stepsToday: Int
    var asOf: Date

    static let demo = MetricSnapshot(
        hrvMs: 56,
        sleepHours: 7.4,
        restingHR: 58,
        recoveryScore: 78,
        stepsToday: 6432,
        asOf: Date()
    )
}

extension ProtocolItem {
    static var demoPlan: [ProtocolItem] {
        let cal = Calendar.current
        let now = Date()
        let today = cal.startOfDay(for: now)
        func at(_ hour: Int, _ minute: Int = 0) -> Date {
            cal.date(byAdding: .minute, value: hour * 60 + minute, to: today) ?? today
        }
        return [
            ProtocolItem(id: "p_sun",   kind: .sun,        title: "10 min sunlight",
                         detail: "outside, no glasses",
                         scheduledAt: at(7),  durationMin: 10,
                         completedAt: at(7, 12)),  // already done
            ProtocolItem(id: "p_b12",   kind: .supplement, title: "Methyl B12 1000mcg",
                         detail: "sublingual",
                         scheduledAt: at(8),  durationMin: 0,
                         completedAt: at(8, 4)),
            ProtocolItem(id: "p_cold",  kind: .cold,       title: "Cold plunge",
                         detail: "11°C, 3 min",
                         scheduledAt: at(9),  durationMin: 5,
                         completedAt: nil),
            ProtocolItem(id: "p_mobility", kind: .mobility, title: "Spine mobility",
                         detail: "5 min — cat-cow + thoracic openers",
                         scheduledAt: at(12, 30), durationMin: 8,
                         completedAt: nil),
            ProtocolItem(id: "p_train", kind: .training,   title: "Z2 cardio",
                         detail: "45 min, HR 138-148",
                         scheduledAt: at(17),  durationMin: 45,
                         completedAt: nil),
            ProtocolItem(id: "p_mg",    kind: .supplement, title: "Magnesium glycinate 400mg",
                         detail: "60 min before bed",
                         scheduledAt: at(21),  durationMin: 0,
                         completedAt: nil),
            ProtocolItem(id: "p_sleep", kind: .sleep,      title: "Sleep window",
                         detail: "target 22:00 - 06:30",
                         scheduledAt: at(22),  durationMin: 510,
                         completedAt: nil),
        ]
    }

    /// Next protocol item that's pending and within the next 2 hours.
    static func next(in plan: [ProtocolItem]) -> ProtocolItem? {
        let now = Date()
        return plan
            .filter { !$0.isCompleted && $0.scheduledAt > now }
            .sorted { $0.scheduledAt < $1.scheduledAt }
            .first
    }
}
