//
//  help_about_screen.swift
//  max_improved
//
//  Created by Stas on 11/17/26.
//


import SwiftUI

struct HelpAboutScreen: View {
    var body: some View {
        Form {
            Section {
                NavigationLink {
                    HelpScreen()
                } label: {
                    Label("Help", systemImage: "questionmark.circle")
                }

                NavigationLink {
                    PrivacyPolicyScreen()
                } label: {
                    Label("Privacy Policy", systemImage: "hand.raised")
                }

                NavigationLink {
                    AboutScreen()
                } label: {
                    Label("About", systemImage: "info.circle")
                }
            }
        }
        .navigationTitle("Help & About")
        .navigationBarTitleDisplayMode(.inline)
    }
}
