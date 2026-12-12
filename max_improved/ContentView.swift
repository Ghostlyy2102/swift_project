//
//  ContentView.swift
//  max_improved
//
//  Created by Stas on 11/17/26.
//


import SwiftUI
import Supabase

struct ContentView: View {
    @State private var session: Session?
    @State private var isCheckingSession = true

    @AppStorage("appAppearance")
    private var appearance = AppAppearance.system.rawValue

    private var selectedAppearance: AppAppearance {
        AppAppearance(rawValue: appearance) ?? .system
    }

    var body: some View {
        Group {
            if isCheckingSession {
                ProgressView()
            } else if session == nil {
                AuthScreen()
            } else {
                MainTabView()
            }
        }
        .preferredColorScheme(selectedAppearance.colorScheme)
        .task {
            for await (_, newSession) in supabase.auth.authStateChanges {
                session = newSession
                isCheckingSession = false
            }
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            ContactsScreen()
                .tabItem {
                    Label("Contacts", systemImage: "person.text.rectangle")
                }

            ChatsScreen()
                .tabItem {
                    Label("Chats", systemImage: "message")
                }

            SettingsScreen()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
        }
    }
}

#Preview {
    ContentView()
}
