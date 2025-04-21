//
//  TextSharerApp.swift
//  TextSharer
//
//  Created by Adon Omeri on 20/4/2025.
//

import SwiftUI
import SwiftData

@main
struct TextSharerApp: App {
    let container: ModelContainer
    @StateObject private var syncManager = NoteSyncManager.shared
    
    init() {
        do {
            container = try ModelContainer(for: Note.self)
        } catch {
            fatalError("Failed to create ModelContainer for Note: \(error.localizedDescription)")
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(container)
                .environmentObject(syncManager)
        }
    }
}
