//
//  ProtocolAttributes.swift
//  NoriCompanionLiveActivity
//
//  Shared between host app and widget extension. ContentState carries
//  enough for the activity to render BOTH a countdown (window opens in N
//  min) and an in-progress state (window is running, time-remaining).
//

import ActivityKit

public enum ProtocolPhase: String, Codable, Hashable {
    case upcoming    // window opens in N minutes
    case running     // window is open, N seconds remaining
    case completedJustNow
}

public struct ProtocolAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var phase: ProtocolPhase
        public var protocolKind: String     // "cold", "training", "supplement"
        public var title: String
        public var detail: String
        public var secondsUntilStart: Int
        public var secondsRemaining: Int    // when phase == .running
        public var recoveryScore: Int       // 0-100; shown on the trailing edge

        public init(phase: ProtocolPhase, protocolKind: String, title: String,
                    detail: String, secondsUntilStart: Int, secondsRemaining: Int,
                    recoveryScore: Int) {
            self.phase = phase
            self.protocolKind = protocolKind
            self.title = title
            self.detail = detail
            self.secondsUntilStart = secondsUntilStart
            self.secondsRemaining = secondsRemaining
            self.recoveryScore = recoveryScore
        }
    }

    public var protocolId: String
    public init(protocolId: String) { self.protocolId = protocolId }
}
