//
//  contacts_service.swift
//  max_improved
//
//  Created by Stas on 11/18/26.
//



import Contacts
import Foundation
import Supabase

private struct ContactRecord: Decodable {
    let contactId: UUID

    enum CodingKeys: String, CodingKey {
        case contactId = "contact_id"
    }
}

enum ContactsServiceError: LocalizedError {
    case accessDenied
    case accessRestricted

    var errorDescription: String? {
        switch self {
        case .accessDenied:
            return "Access to contacts is denied."
        case .accessRestricted:
            return "Access to contacts is restricted."
        }
    }
}

struct ContactsService {
    
    func addContact(_ contactId: UUID) async throws {
        let user = try await supabase.auth.session.user

        let record = ContactInsert(
            userId: user.id,
            contactId: contactId
        )

        try await supabase
            .from("contacts")
            .upsert(record, onConflict: "user_id,contact_id")
            .execute()
    }

    func removeContact(_ contactId: UUID) async throws {
        let user = try await supabase.auth.session.user

        try await supabase
            .from("contacts")
            .delete()
            .eq("user_id", value: user.id)
            .eq("contact_id", value: contactId)
            .execute()
    }
    
    func fetchSavedContactIDs() async throws -> Set<UUID> {
        let user = try await supabase.auth.session.user

        let records: [ContactRecord] = try await supabase
            .from("contacts")
            .select("contact_id")
            .eq("user_id", value: user.id)
            .execute()
            .value

        return Set(records.map(\.contactId))
    }
    
    func fetchSavedContacts() async throws -> [MatchedUser] {
        let user = try await supabase.auth.session.user

        let records: [ContactRecord] = try await supabase
            .from("contacts")
            .select("contact_id")
            .eq("user_id", value: user.id)
            .execute()
            .value

        let contactIDs = records.map(\.contactId)

        guard !contactIDs.isEmpty else {
            return []
        }

        let profiles: [MatchedUser] = try await supabase
            .from("profiles")
            .select("id, display_name, about, avatar_path")
            .in("id", values: contactIDs)
            .execute()
            .value

        return profiles
    }

    func fetchContacts() async throws -> [PhoneContact] {
        let status = CNContactStore.authorizationStatus(for: .contacts)

        switch status {
        case .authorized, .limited:
            break

        case .notDetermined:
            let store = CNContactStore()

            let granted: Bool = try await withCheckedThrowingContinuation {
                (continuation: CheckedContinuation<Bool, Error>) in

                store.requestAccess(for: .contacts) { granted, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: granted)
                    }
                }
            }

            guard granted else {
                throw ContactsServiceError.accessDenied
            }

        case .denied:
            throw ContactsServiceError.accessDenied

        case .restricted:
            throw ContactsServiceError.accessRestricted

        @unknown default:
            throw ContactsServiceError.accessDenied
        }

        return try await loadContacts()
    }
    
    func isContact(_ contactId: UUID) async throws -> Bool {
        let user = try await supabase.auth.session.user

        let records: [ContactRecord] = try await supabase
            .from("contacts")
            .select("contact_id")
            .eq("user_id", value: user.id)
            .eq("contact_id", value: contactId)
            .execute()
            .value

        return !records.isEmpty
    }

    private func loadContacts() async throws -> [PhoneContact] {
        try await withCheckedThrowingContinuation {
            (continuation: CheckedContinuation<[PhoneContact], Error>) in

            DispatchQueue.global(qos: .userInitiated).async {
                let store = CNContactStore()

                let keys: [CNKeyDescriptor] = [
                    CNContactIdentifierKey as CNKeyDescriptor,
                    CNContactGivenNameKey as CNKeyDescriptor,
                    CNContactFamilyNameKey as CNKeyDescriptor,
                    CNContactPhoneNumbersKey as CNKeyDescriptor,
                    CNContactThumbnailImageDataKey as CNKeyDescriptor
                ]

                let request = CNContactFetchRequest(
                    keysToFetch: keys
                )

                var result: [PhoneContact] = []

                do {
                    try store.enumerateContacts(with: request) {
                        contact, _ in

                        let phoneNumbers = contact.phoneNumbers.map {
                            $0.value.stringValue
                        }

                        guard !phoneNumbers.isEmpty else {
                            return
                        }

                        let displayName = [
                            contact.givenName,
                            contact.familyName
                        ]
                        .filter { !$0.isEmpty }
                        .joined(separator: " ")

                        let finalName = displayName.isEmpty
                            ? phoneNumbers[0]
                            : displayName

                        result.append(
                            PhoneContact(
                                id: contact.identifier,
                                name: finalName,
                                phoneNumbers: phoneNumbers,
                                imageData: contact.thumbnailImageData
                            )
                        )
                    }

                    result.sort {
                        $0.name.localizedCaseInsensitiveCompare($1.name)
                            == .orderedAscending
                    }

                    continuation.resume(returning: result)

                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}

private struct ContactInsert: Encodable {
    let userId: UUID
    let contactId: UUID

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case contactId = "contact_id"
    }
}
