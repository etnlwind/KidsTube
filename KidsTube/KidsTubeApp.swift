//
//  KidsTubeApp.swift
//  KidsTube
//
//  Created by RYU Sangjin on 3/22/26.
//

import SwiftUI

@main
struct KidsTubeApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
#if os(macOS)
                .frame(minWidth: 900, minHeight: 600)
#endif
        }
#if os(macOS)
        .defaultSize(width: 1280, height: 800)
#endif
    }
}
