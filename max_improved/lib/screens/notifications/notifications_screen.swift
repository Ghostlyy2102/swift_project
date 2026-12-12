//
//  notifications_screen.swift
//  max_improved
//
//  Created by Stas on 11/17/26.
//



import SwiftUI
import UIKit

struct NotificationsScreen: View {
    @State private var settings: UserSettings?

    @State private var isLoading = true
    @State private var isSaving = false

    @State private var showPermissionAlert = false
    @State private var showError = false
    @State private var errorMessage = ""

    private let settingsService = UserSettingsService()

    @Environment(\.openURL) private var openURL

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading settings...")
            } else if let settings {
                notificationForm(settings)
            } else {
                ContentUnavailableView(
                    "Settings unavailable",
                    systemImage: "bell.slash",
                    description: Text("Couldn't load your notification settings.")
                )
            }
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadSettings()
        }
        .alert("Notifications disabled", isPresented: $showPermissionAlert) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }

            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Allow notifications in your device settings to receive message alerts.")
        }
        .alert("Error", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }

    private func notificationForm(_ settings: UserSettings) -> some View {
        Form {
            Section {
                Toggle(
                    "Push notifications",
                    isOn: Binding(
                        get: { settings.pushNotificationsEnabled },
                        set: { newValue in
                            Task {
                                await setPushNotifications(newValue)
                            }
                        }
                    )
                )

                Toggle(
                    "Sound",
                    isOn: Binding(
                        get: { settings.notificationSoundEnabled },
                        set: { newValue in
                            Task {
                                await updateSettings {
                                    $0.notificationSoundEnabled = newValue
                                }
                            }
                        }
                    )
                )
                .disabled(!settings.pushNotificationsEnabled)

                Toggle(
                    "Message previews",
                    isOn: Binding(
                        get: { settings.messagePreviewsEnabled },
                        set: { newValue in
                            Task {
                                await updateSettings {
                                    $0.messagePreviewsEnabled = newValue
                                }
                            }
                        }
                    )
                )
                .disabled(!settings.pushNotificationsEnabled)
            } footer: {
                Text("Manage notifications and choose what information appears in them.")
            }

            Section {
                Toggle(
                    "In-app haptics",
                    isOn: Binding(
                        get: { settings.inAppHapticsEnabled },
                        set: { newValue in
                            Task {
                                await updateSettings {
                                    $0.inAppHapticsEnabled = newValue
                                }
                            }
                        }
                    )
                )
            } footer: {
                Text("Enable haptic feedback when interacting with the app.")
            }
        }
        .disabled(isSaving)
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
    private func setPushNotifications(_ isEnabled: Bool) async {
        guard var updatedSettings = settings else { return }

        if isEnabled {
            isSaving = true
            defer { isSaving = false }

            let granted = await NotificationService.requestAuthorization()

            guard granted else {
                showPermissionAlert = true
                return
            }
        }

        updatedSettings.pushNotificationsEnabled = isEnabled
        await saveSettings(updatedSettings)
    }

    @MainActor
    private func updateSettings(
        _ changes: (inout UserSettings) -> Void
    ) async {
        guard var updatedSettings = settings else { return }

        changes(&updatedSettings)
        await saveSettings(updatedSettings)
    }

    @MainActor
    private func saveSettings(_ updatedSettings: UserSettings) async {
        isSaving = true
        defer { isSaving = false }

        do {
            try await settingsService.updateSettings(updatedSettings)
            settings = updatedSettings
        } catch {
            errorMessage = error.localizedDescription
            showError = true

            await loadSettings()
        }
    }
}

#Preview {
    NavigationStack {
        NotificationsScreen()
    }
}

