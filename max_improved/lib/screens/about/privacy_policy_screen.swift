//
//  Privacy_policy_screen.swift
//  max_improved
//
//  Created by Stas on 11/17/26.
//


import SwiftUI

struct PrivacyPolicyScreen: View {
    var body: some View {
        Form {
            Section {
                Text("Privacy Policy")
                    .font(.headline)

                Text("Information about data collection, storage and processing will be provided here.")
                    .foregroundStyle(.secondary)
            }

            Section("Your privacy") {
                Text("The privacy policy will be updated when the application's data storage and messaging functionality are finalized.")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Privacy Policy")
        .navigationBarTitleDisplayMode(.inline)
    }
}
