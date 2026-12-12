//
//  privacy_visibility.swift
//  max_improved
//
//  Created by Stas on 11/17/26.
//


import Foundation

enum PrivacyVisibility: String, CaseIterable, Identifiable {
    case everyone
    case contacts
    case nobody

    var id: String { rawValue }

    var title: String {
        switch self {
        case .everyone: return "Everyone"
        case .contacts: return "Contacts"
        case .nobody: return "Nobody"
        }
    }
}
