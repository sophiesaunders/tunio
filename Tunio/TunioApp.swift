//
//  TunioApp.swift
//  Tunio
//
//  Created by Sophie Saunders on 6/3/24.
//

import SwiftUI

@main
struct TunioApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
            #if os(macOS)
                .frame(minWidth: 360, minHeight: 680)
            #endif
        }
        #if os(macOS)
        // Open tall like a phone; widening the window switches to two columns.
        .defaultSize(width: 420, height: 860)
        .windowResizability(.contentMinSize)
        #endif
    }
}
