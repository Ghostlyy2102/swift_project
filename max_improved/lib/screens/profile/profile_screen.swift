//
//  profile_screen.swift
//  max_improved
//
//  Created by Stas on 11/17/26.
//


import SwiftUI
import PhotosUI
import Supabase
import Auth
import UIKit

struct ProfileScreen: View {
    @State private var name = ""
    @State private var email = ""
    @State private var about = ""

    @State private var avatarData: Data? = nil
    @State private var profile: Profile? = nil

    @State private var selectedPhoto: PhotosPickerItem? = nil
    @State private var isAvatarChanged = false
    @State private var shouldRemoveAvatar = false

    @State private var isLoading = false
    @State private var isSaving = false

    @State private var showError = false
    @State private var errorMessage = ""
    
    @State private var phone = ""

    private let phoneService = PhoneService()

    private let profileService = ProfileService()

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading profile...")
            } else {
                profileForm
            }
        }
        .navigationTitle("Edit profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    Task {
                        await saveProfile()
                    }
                } label: {
                    if isSaving {
                        ProgressView()
                    } else {
                        Text("Save")
                    }
                }
                .disabled(
                    isLoading ||
                    isSaving ||
                    name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                )
            }
        }
        .task {
            await loadProfile()
        }
        .onChange(of: selectedPhoto) { _, newPhoto in
            Task {
                await loadSelectedPhoto(newPhoto)
            }
        }
        .alert("Error", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }

    private var profileForm: some View {
        Form {
            Section {
                VStack(spacing: 12) {
                    PhotosPicker(
                        selection: $selectedPhoto,
                        matching: .images
                    ) {
                        ZStack(alignment: .bottomTrailing) {
                            avatar
                                .frame(width: 100, height: 100)
                                .clipShape(Circle())

                            Image(systemName: "camera.fill")
                                .font(.caption)
                                .foregroundStyle(.white)
                                .padding(9)
                                .background(.tint, in: Circle())
                        }
                    }

                    Button("Remove photo", role: .destructive) {
                        avatarData = nil
                        isAvatarChanged = false
                        shouldRemoveAvatar = true
                        selectedPhoto = nil
                    }
                    .font(.footnote)
                    .disabled(profile?.avatarPath == nil && avatarData == nil)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }

            Section("Personal information") {
                TextField("Name", text: $name)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .onChange(of: name) {
                        if name.count > 30 {
                            name = String(name.prefix(30))
                        }
                    }
                
                TextField("Phone number", text: $phone)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)

                TextField("About me", text: $about, axis: .vertical)
                    .lineLimit(2...4)
                    .onChange(of: about) {
                        if about.count > 100 {
                            about = String(about.prefix(100))
                        }
                    }

                HStack {
                    Text("Email")
                    Spacer()
                    Text(email)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .disabled(isSaving)
    }

    private var avatar: some View {
        Group {
            if let avatarData,
               let image = UIImage(data: avatarData) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .foregroundStyle(.tertiary)
            }
        }
    }

    @MainActor
    private func loadProfile() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let loadedProfile = try await profileService.fetchProfile()
            profile = loadedProfile

            name = loadedProfile.displayName
            about = loadedProfile.about

            let user = try await supabase.auth.session.user
            email = user.email ?? ""
            phone = try await phoneService.fetchPhone()

            if let path = loadedProfile.avatarPath {
                avatarData = try? await profileService.downloadAvatar(path: path)
            } else {
                avatarData = nil
            }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    @MainActor
    private func loadSelectedPhoto(_ photo: PhotosPickerItem?) async {
        guard let photo,
              let data = try? await photo.loadTransferable(type: Data.self),
              let image = UIImage(data: data),
              let jpegData = image.jpegData(compressionQuality: 0.8) else {
            return
        }

        avatarData = jpegData
        isAvatarChanged = true
        shouldRemoveAvatar = false
    }

    @MainActor
    private func saveProfile() async {
        guard let profile else { return }

        isSaving = true
        defer { isSaving = false }

        var uploadedAvatarPath: String?

        var profileUpdated = false
        
        do {
            let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            let trimmedAbout = about.trimmingCharacters(in: .whitespacesAndNewlines)

            var avatarPath = profile.avatarPath

            if isAvatarChanged, let avatarData {
                let newPath = try await profileService.uploadAvatar(avatarData)
                uploadedAvatarPath = newPath
                avatarPath = newPath
            } else if shouldRemoveAvatar {
                avatarPath = nil
            }

            try await profileService.updateProfile(
                displayName: trimmedName,
                about: trimmedAbout,
                avatarPath: avatarPath
            )
            
            profileUpdated = true

            if let oldPath = profile.avatarPath,
               oldPath != avatarPath {
                try? await profileService.deleteAvatar(path: oldPath)
            }

            self.profile = Profile(
                id: profile.id,
                displayName: trimmedName,
                about: trimmedAbout,
                avatarPath: avatarPath
            )
            
            try await phoneService.savePhone(normalizePhone(phone))

            name = trimmedName
            about = trimmedAbout
            
            phone = normalizePhone(phone)

            isAvatarChanged = false
            shouldRemoveAvatar = false
            selectedPhoto = nil

        } catch {
            if !profileUpdated, let uploadedAvatarPath {
                try? await profileService.deleteAvatar(path: uploadedAvatarPath)
            }

            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    private func normalizePhone(_ value: String) -> String {
        let digits = value.filter { $0.isNumber }

        guard !digits.isEmpty else {
            return ""
        }

        return "+\(digits)"
    }
}

#Preview {
    NavigationStack {
        ProfileScreen()
    }
}
