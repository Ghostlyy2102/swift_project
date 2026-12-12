//
//  help_screen.dart.swift
//  max_improved
//
//  Created by Stas on 11/17/26.
//


import SwiftUI

struct HelpScreen: View {
    var body: some View {
        Form {
            Section {
                DisclosureGroup("How can I edit my profile?") {
                    Text("Open Settings, select your profile and update your personal information or profile photo.")
                        .foregroundStyle(.secondary)
                }

                DisclosureGroup("How can I change the app appearance?") {
                    Text("Open Settings and select Appearance. You can choose System, Light or Dark mode.")
                        .foregroundStyle(.secondary)
                }

                DisclosureGroup("How can I manage notifications?") {
                    Text("Open Settings and select Notifications to manage notification preferences.")
                        .foregroundStyle(.secondary)
                }

                DisclosureGroup("How can I clear temporary files?") {
                    Text("Open Settings, select Storage & Data and tap Clear cache.")
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Frequently asked questions")
            }
        }
        .navigationTitle("Help")
        .navigationBarTitleDisplayMode(.inline)
    }
}
