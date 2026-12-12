//
//  contacts_picker_screen.swift
//  max_improved
//
//  Created by Stas on 11/18/26.
//


import SwiftUI
import UIKit

struct ContactsPickerScreen: View {
    @Environment(\.dismiss) private var dismiss

    let onAdd: ([PhoneContact]) -> Void

    @State private var contacts: [PhoneContact] = []
    @State private var selectedIDs: Set<String> = []

    @State private var searchText = ""
    @State private var isLoading = true
    @State private var accessDenied = false
    @State private var errorMessage: String?

    private var filteredContacts: [PhoneContact] {
        guard !searchText.isEmpty else {
            return contacts
        }

        return contacts.filter { contact in
            contact.name.localizedCaseInsensitiveContains(searchText)
            || contact.phoneNumbers.contains {
                $0.localizedCaseInsensitiveContains(searchText)
            }
        }
    }

    private var selectedContacts: [PhoneContact] {
        contacts.filter {
            selectedIDs.contains($0.id)
        }
    }

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading contacts...")
            } else if accessDenied {
                permissionView
            } else if let errorMessage {
                ContentUnavailableView(
                    "Unable to load contacts",
                    systemImage: "exclamationmark.triangle",
                    description: Text(errorMessage)
                )
            } else if filteredContacts.isEmpty {
                ContentUnavailableView.search(text: searchText)
            } else {
                contactsList
            }
        }
        .navigationTitle("Add contacts")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $searchText,
            prompt: "Search contacts"
        )
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Add (\(selectedIDs.count))") {
                    onAdd(selectedContacts)
                    dismiss()
                }
                .disabled(selectedIDs.isEmpty)
            }
        }
        .task {
            await loadContacts()
        }
    }

    private var contactsList: some View {
        List {
            ForEach(filteredContacts) { contact in
                Button {
                    toggleSelection(for: contact)
                } label: {
                    ContactSelectionRow(
                        contact: contact,
                        isSelected: selectedIDs.contains(contact.id)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .listStyle(.plain)
    }

    private var permissionView: some View {
        ContentUnavailableView {
            Label(
                "Contacts access required",
                systemImage: "person.crop.circle.badge.exclamationmark"
            )
        } description: {
            Text("Allow access to your contacts in Settings to select people.")
        } actions: {
            Button("Open Settings") {
                guard let url = URL(
                    string: UIApplication.openSettingsURLString
                ) else {
                    return
                }

                UIApplication.shared.open(url)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func toggleSelection(for contact: PhoneContact) {
        if selectedIDs.contains(contact.id) {
            selectedIDs.remove(contact.id)
        } else {
            selectedIDs.insert(contact.id)
        }
    }

    @MainActor
    private func loadContacts() async {
        isLoading = true

        defer {
            isLoading = false
        }

        do {
            contacts = try await ContactsService().fetchContacts()
        } catch ContactsServiceError.accessDenied,
                ContactsServiceError.accessRestricted {
            accessDenied = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct ContactSelectionRow: View {
    let contact: PhoneContact
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            avatar

            VStack(alignment: .leading, spacing: 4) {
                Text(contact.name)
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text(contact.phoneNumbers.first ?? "")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(
                systemName: isSelected
                    ? "checkmark.circle.fill"
                    : "circle"
            )
            .font(.title2)
            .foregroundStyle(
                isSelected ? Color.accentColor : Color.secondary
            )
        }
        .contentShape(Rectangle())
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var avatar: some View {
        if let imageData = contact.imageData,
           let image = UIImage(data: imageData) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 48, height: 48)
                .clipShape(Circle())
        } else {
            ZStack {
                Circle()
                    .fill(Color.gray.opacity(0.15))

                Image(systemName: "person.fill")
                    .foregroundStyle(.secondary)
            }
            .frame(width: 48, height: 48)
        }
    }
}
