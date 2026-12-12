//
//  phone_contact.swift
//  max_improved
//
//  Created by Stas on 11/18/26.
//


import Foundation

struct PhoneContact: Identifiable, Hashable {
    let id: String
    let name: String
    let phoneNumbers: [String]
    let imageData: Data?
}
