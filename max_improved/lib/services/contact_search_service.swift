//
//  contact_search_service.swift
//  max_improved
//
//  Created by Stas on 11/18/26.
//


import Foundation
import Supabase

private struct ContactSearchResponse: Decodable {
    let users: [MatchedUser]
}

private struct ContactSearchRequest: Encodable {
    let query: String?
    let phoneNumbers: [String]?

    enum CodingKeys: String, CodingKey {
        case query
        case phoneNumbers = "phone_numbers"
    }
}

struct ContactSearchService {
    func search(query: String) async throws -> [MatchedUser] {
        let value = query.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !value.isEmpty else { return [] }

        let containsLetters = value.rangeOfCharacter(
            from: .letters
        ) != nil

        let request = ContactSearchRequest(
            query: containsLetters ? value : nil,
            phoneNumbers: containsLetters ? nil : [normalizePhone(value)]
        )

        let response: ContactSearchResponse = try await supabase.functions
            .invoke(
                "search-contacts",
                options: FunctionInvokeOptions(body: request)
            )

        return response.users
    }

    func searchContacts(_ contacts: [PhoneContact]) async throws -> [MatchedUser] {
        let numbers = Array(
            Set(
                contacts
                    .flatMap { $0.phoneNumbers }
                    .map(normalizePhone)
                    .filter { !$0.isEmpty }
            )
        )

        guard !numbers.isEmpty else { return [] }

        let request = ContactSearchRequest(
            query: nil,
            phoneNumbers: numbers
        )

        let response: ContactSearchResponse = try await supabase.functions
            .invoke(
                "search-contacts",
                options: FunctionInvokeOptions(body: request)
            )

        return response.users
    }

    private func normalizePhone(_ value: String) -> String {
        let digits = value.filter { $0.isNumber }
        return digits.isEmpty ? "" : "+\(digits)"
    }
}
