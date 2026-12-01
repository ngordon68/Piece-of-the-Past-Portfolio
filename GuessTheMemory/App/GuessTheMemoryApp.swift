//
//  GuessTheMemoryApp.swift
//  GuessTheMemory
//
//  Created by Nicholas Gordon on 9/25/26.
//

import SwiftUI

@main
struct GuessTheMemoryApp: App {
    init() {
        #if DEBUG
        ScreenshotMode.seed()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            MainMenuView()
                .tint(Palette.accent)
        }
    }
}
