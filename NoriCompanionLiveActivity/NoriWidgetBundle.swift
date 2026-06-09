//
//  NoriWidgetBundle.swift
//  NoriCompanionLiveActivity
//
//  - TodayPlanWidget   : home/lock screen widget (small / medium / accessoryRectangular / accessoryCircular)
//  - ProtocolLiveActivity : ActivityKit for the active or imminent protocol window
//

import WidgetKit
import SwiftUI
import ActivityKit

@main
struct NoriWidgetBundle: WidgetBundle {
    var body: some Widget {
        TodayPlanWidget()
        ProtocolLiveActivity()
    }
}

// MARK: - Today Plan Widget

struct TodayPlanEntry: TimelineEntry {
    let date: Date
    let nextItemTitle: String
    let nextItemDetail: String
    let nextItemIcon: String
    let nextItemTint: String     // hex-ish key — widget maps to Color
    let nextItemInMinutes: Int
    let recoveryScore: Int
    let hrvMs: Int
    let completedToday: Int
    let totalToday: Int

    static let preview = TodayPlanEntry(
        date: Date(),
        nextItemTitle: "Cold plunge",
        nextItemDetail: "11°C, 3 min",
        nextItemIcon: "snowflake",
        nextItemTint: "cyan",
        nextItemInMinutes: 22,
        recoveryScore: 78,
        hrvMs: 56,
        completedToday: 2,
        totalToday: 7
    )
}

struct TodayPlanProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayPlanEntry { .preview }
    func getSnapshot(in context: Context, completion: @escaping (TodayPlanEntry) -> Void) { completion(.preview) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayPlanEntry>) -> Void) {
        // Production reads the latest entry from App Group storage that the host
        // app refreshes whenever the plan ticks. Demo just shows the preview.
        completion(Timeline(entries: [.preview], policy: .after(Date().addingTimeInterval(600))))
    }
}

struct TodayPlanWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TodayPlanWidget", provider: TodayPlanProvider()) { entry in
            TodayPlanWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    LinearGradient(
                        colors: [Color(red: 0.12, green: 0.16, blue: 0.27),
                                 Color(red: 0.18, green: 0.24, blue: 0.38)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                }
        }
        .configurationDisplayName("Today's plan")
        .description("Next protocol window + recovery score, glanceable.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular])
    }
}

private func tintColor(_ key: String) -> Color {
    switch key {
    case "indigo": return .indigo
    case "purple": return .purple
    case "mint":   return .mint
    case "cyan":   return .cyan
    case "teal":   return .teal
    case "green":  return .green
    case "orange": return .orange
    case "yellow": return .yellow
    default:       return .indigo
    }
}

struct TodayPlanWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TodayPlanEntry

    var body: some View {
        switch family {
        case .systemMedium:         medium
        case .accessoryRectangular: rectangular
        case .accessoryCircular:    circular
        default:                    small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: entry.nextItemIcon)
                    .foregroundStyle(tintColor(entry.nextItemTint))
                Text("NEXT")
                    .font(.caption2.weight(.heavy))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.6))
            }
            Text(entry.nextItemTitle)
                .font(.headline)
                .foregroundStyle(.white)
                .lineLimit(2)
            Text(minutesLabel)
                .font(.caption.monospacedDigit())
                .foregroundStyle(tintColor(entry.nextItemTint))
            Spacer(minLength: 0)
            HStack {
                Text("REC")
                    .font(.caption2.weight(.heavy))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.5))
                Text("\(entry.recoveryScore)")
                    .font(.subheadline.monospacedDigit().bold())
                    .foregroundStyle(recoveryColor)
                Spacer()
                Text("\(entry.completedToday)/\(entry.totalToday)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
    }

    private var medium: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Image(systemName: entry.nextItemIcon)
                        .font(.headline)
                        .foregroundStyle(tintColor(entry.nextItemTint))
                    Text("NEXT")
                        .font(.caption.weight(.heavy))
                        .tracking(1.5)
                        .foregroundStyle(.white.opacity(0.6))
                }
                Text(entry.nextItemTitle)
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                Text(entry.nextItemDetail)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
                Spacer(minLength: 0)
                Text(minutesLabel)
                    .font(.subheadline.monospacedDigit().bold())
                    .foregroundStyle(tintColor(entry.nextItemTint))
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 8) {
                VStack(alignment: .trailing, spacing: 2) {
                    Text("RECOVERY")
                        .font(.caption2.weight(.heavy))
                        .tracking(1.3)
                        .foregroundStyle(.white.opacity(0.5))
                    Text("\(entry.recoveryScore)")
                        .font(.title.monospacedDigit().bold())
                        .foregroundStyle(recoveryColor)
                }
                VStack(alignment: .trailing, spacing: 2) {
                    Text("HRV")
                        .font(.caption2.weight(.heavy))
                        .tracking(1.3)
                        .foregroundStyle(.white.opacity(0.5))
                    Text("\(entry.hrvMs)ms")
                        .font(.subheadline.monospacedDigit().bold())
                        .foregroundStyle(.white)
                }
                Text("\(entry.completedToday) of \(entry.totalToday) today")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.65))
            }
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: entry.nextItemIcon)
                Text(entry.nextItemTitle).font(.headline).lineLimit(1)
            }
            Text("in \(minutesLabel) · REC \(entry.recoveryScore)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    private var circular: some View {
        Gauge(value: Double(entry.recoveryScore), in: 0...100) {
            Image(systemName: "heart.fill")
        } currentValueLabel: {
            Text("\(entry.recoveryScore)")
                .font(.caption2.monospacedDigit().bold())
        }
        .gaugeStyle(.accessoryCircular)
        .tint(recoveryColor)
    }

    private var minutesLabel: String {
        let m = entry.nextItemInMinutes
        if m < 60 { return "in \(m)m" }
        return "in \(m / 60)h \(m % 60)m"
    }

    private var recoveryColor: Color {
        switch entry.recoveryScore {
        case 0..<40:  return .red
        case 40..<65: return .orange
        case 65..<85: return .green
        default:      return .mint
        }
    }
}

// MARK: - Protocol Live Activity

struct ProtocolLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ProtocolAttributes.self) { context in
            lockScreen(context.state)
                .padding()
                .activityBackgroundTint(Color.black.opacity(0.55))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: iconName(context.state.protocolKind))
                        .foregroundStyle(tintColor(tintKey(context.state.protocolKind)))
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("REC \(context.state.recoveryScore)")
                        .font(.caption.monospacedDigit().bold())
                        .foregroundStyle(.secondary)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.title).font(.headline)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    bottomRow(context.state)
                }
            } compactLeading: {
                Image(systemName: iconName(context.state.protocolKind))
                    .foregroundStyle(tintColor(tintKey(context.state.protocolKind)))
            } compactTrailing: {
                Text(compactTrailing(context.state))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(tintColor(tintKey(context.state.protocolKind)))
            } minimal: {
                Image(systemName: iconName(context.state.protocolKind))
                    .foregroundStyle(tintColor(tintKey(context.state.protocolKind)))
            }
        }
    }

    @ViewBuilder
    private func lockScreen(_ s: ProtocolAttributes.ContentState) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: iconName(s.protocolKind))
                    .foregroundStyle(tintColor(tintKey(s.protocolKind)))
                Text(s.title)
                    .font(.headline).foregroundStyle(.white)
                Spacer()
                if s.phase == .upcoming {
                    Text("in \(formatSeconds(s.secondsUntilStart))")
                        .font(.subheadline.monospacedDigit().bold())
                        .foregroundStyle(tintColor(tintKey(s.protocolKind)))
                } else if s.phase == .running {
                    Text(formatSeconds(s.secondsRemaining))
                        .font(.subheadline.monospacedDigit().bold())
                        .foregroundStyle(tintColor(tintKey(s.protocolKind)))
                }
            }
            Text(s.detail)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(2)
            HStack {
                Text("Recovery \(s.recoveryScore)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(recoveryColor(s.recoveryScore))
                Spacer()
                if s.phase == .running {
                    Text("In progress").font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.7))
                }
            }
        }
    }

    private func bottomRow(_ s: ProtocolAttributes.ContentState) -> some View {
        HStack {
            Text(s.detail).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            Spacer()
            if s.phase == .upcoming {
                Text("in \(formatSeconds(s.secondsUntilStart))")
                    .font(.caption.monospacedDigit().bold())
            } else if s.phase == .running {
                Text(formatSeconds(s.secondsRemaining) + " left")
                    .font(.caption.monospacedDigit().bold())
            }
        }
    }

    private func compactTrailing(_ s: ProtocolAttributes.ContentState) -> String {
        if s.phase == .upcoming { return formatSeconds(s.secondsUntilStart) }
        if s.phase == .running  { return formatSeconds(s.secondsRemaining) }
        return ""
    }

    private func iconName(_ kind: String) -> String {
        switch kind {
        case "supplement": return "pills.fill"
        case "sleep":      return "moon.zzz.fill"
        case "mobility":   return "figure.flexibility"
        case "cold":       return "snowflake"
        case "breath":     return "wind"
        case "nutrition":  return "leaf.fill"
        case "training":   return "figure.run"
        case "sun":        return "sun.max.fill"
        default:           return "circle.fill"
        }
    }

    private func tintKey(_ kind: String) -> String {
        switch kind {
        case "supplement": return "indigo"
        case "sleep":      return "purple"
        case "mobility":   return "mint"
        case "cold":       return "cyan"
        case "breath":     return "teal"
        case "nutrition":  return "green"
        case "training":   return "orange"
        case "sun":        return "yellow"
        default:           return "indigo"
        }
    }

    private func recoveryColor(_ s: Int) -> Color {
        switch s {
        case 0..<40:  return .red
        case 40..<65: return .orange
        case 65..<85: return .green
        default:      return .mint
        }
    }

    private func formatSeconds(_ s: Int) -> String {
        if s < 60 { return "\(s)s" }
        let m = s / 60, r = s % 60
        if m < 60 { return r == 0 ? "\(m)m" : "\(m)m \(r)s" }
        let h = m / 60, mm = m % 60
        return mm == 0 ? "\(h)h" : "\(h)h \(mm)m"
    }
}
