//
//  NoriCompanionApp.swift
//  NoriCompanion
//

import SwiftUI

@main
struct NoriCompanionApp: App {
    @State private var engine = PlanEngine.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(engine)
        }
    }
}
