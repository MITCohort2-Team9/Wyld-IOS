//
//  ContentView.swift
//  Wyld-Active-Trek
//
//  Created by iOS SDP Mac33 on 30/11/26.
//

import SwiftUI

/// App root. Routes into feature modules; the Active Trek module lives in `ActiveTrek/`.
struct ContentView: View {
    var body: some View {
        ActiveTrekRootView()
    }
}

#Preview {
    ContentView()
        .environment(AppEnvironment())
}
