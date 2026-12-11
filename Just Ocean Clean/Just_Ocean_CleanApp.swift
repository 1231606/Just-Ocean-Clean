//
//  Just_Ocean_CleanApp.swift
//  Just Ocean Clean
//
//  Created by 1231606 on 2026-12-08.
//

import SwiftUI

@main
struct Just_Ocean_CleanApp: App {
    init() {
        GoogleMapsPlatform.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
