//
//  Wyld_Active_TrekApp.swift
//  Wyld-Active-Trek
//
//  Created by iOS SDP Mac33 on 30/11/26.
//

import SwiftUI

@main
struct Wyld_Active_TrekApp: App {
    @State private var environment: AppEnvironment

    init() {
        FontRegistrar.registerBundledFonts()
        #if DEBUG
        // UI tests start from a clean slate.
        if ProcessInfo.processInfo.arguments.contains("-uiTestReset") {
            let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            try? FileManager.default.removeItem(at: support.appendingPathComponent("ActiveTrek"))
            UserDefaults.standard.removeObject(forKey: "wyld.activeTrek.mapPreferences")
        }
        #endif
        _environment = State(initialValue: AppEnvironment())
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(environment)
        }
    }
}
