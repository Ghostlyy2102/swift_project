//
//  privacy_screen.swift
//  max_improved
//
//  Created by Stas on 11/17/26.
//



import SwiftUI

struct PrivacyScreen: View {
    @State private var settings: UserSettings?
    @State private var isLoading = true
    @State private var isSaving = false

    @State private var showError = false
    @State private var errorMessage = ""

    private let settingsService = UserSettingsService()

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading settings...")
            } else if let settings {
                privacyForm(settings)
            } else {
                ContentUnavailableView(
                    "Settings unavailable",
                    systemImage: "lock.shield",
                    description: Text("Couldn't load your privacy settings.")
                )
            }
        }
        .navigationTitle("Privacy")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadSettings()
        }
        .alert("Error", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }

    private func privacyForm(_ settings: UserSettings) -> some View {
        Form {
            Section {
                visibilityPicker(
                    "Last seen",
                    selection: settings.privacyLastSeen
                ) { newValue in
                    updateSettings {
                        $0.privacyLastSeen = newValue
                    }
                }

                visibilityPicker(
                    "Online status",
                    selection: settings.privacyOnlineStatus
                ) { newValue in
                    updateSettings {
                        $0.privacyOnlineStatus = newValue
                    }
                }

                visibilityPicker(
                    "Profile photo",
                    selection: settings.privacyProfilePhoto
                ) { newValue in
                    updateSettings {
                        $0.privacyProfilePhoto = newValue
                    }
                }
            } footer: {
                Text("Choose who can see your personal information.")
            }

            Section {
                Toggle(
                    "Read receipts",
                    isOn: Binding(
                        get: { settings.privacyReadReceipts },
                        set: { newValue in
                            updateSettings {
                                $0.privacyReadReceipts = newValue
                            }
                        }
                    )
                )
            } footer: {
                Text("If disabled, other users won't see when you have read their messages.")
            }
        }
        .disabled(isSaving)
    }

    private func visibilityPicker(
        _ title: String,
        selection: String,
        onChange: @escaping (String) -> Void
    ) -> some View {
        Picker(title, selection: Binding(
            get: { selection },
            set: { onChange($0) }
        )) {
            ForEach(PrivacyVisibility.allCases) { option in
                Text(option.title)
                    .tag(option.rawValue)
            }
        }
        .pickerStyle(.menu)
    }

    @MainActor
    private func loadSettings() async {
        isLoading = true
        defer { isLoading = false }

        do {
            settings = try await settingsService.fetchSettings()
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    @MainActor
    private func updateSettings(
        _ changes: (inout UserSettings) -> Void
    ) {
        guard var updatedSettings = settings else { return }

        changes(&updatedSettings)
        settings = updatedSettings

        Task {
            isSaving = true
            defer { isSaving = false }

            do {
                try await settingsService.updateSettings(updatedSettings)
            } catch {
                errorMessage = error.localizedDescription
                showError = true

                await loadSettings()
            }
        }
    }
}

#Preview {
    NavigationStack {
        PrivacyScreen()
    }
}
