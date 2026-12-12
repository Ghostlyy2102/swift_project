//
//  storage_screen.swift
//  max_improved
//
//  Created by Stas on 11/17/26.
//


import SwiftUI

struct StorageScreen: View {
    @State private var cacheSize: Int64 = 0
    @State private var showClearConfirmation = false
    @State private var showClearError = false

    var body: some View {
        Form {
            Section {
                HStack {
                    Label("Cache", systemImage: "internaldrive")

                    Spacer()

                    Text(ByteCountFormatter.string(
                        fromByteCount: cacheSize,
                        countStyle: .file
                    ))
                    .foregroundStyle(.secondary)
                }

                Button(role: .destructive) {
                    showClearConfirmation = true
                } label: {
                    Label("Clear cache", systemImage: "trash")
                }
                .disabled(cacheSize == 0)
            } header: {
                Text("Storage usage")
            } footer: {
                Text("Temporary files stored by the app.")
            }

            Section("Export data") {
                Label("Export chat history", systemImage: "square.and.arrow.up")
                    .foregroundStyle(.secondary)

                Text("Export will be available after chat functionality is implemented.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Storage & Data")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            refreshCacheSize()
        }
        .confirmationDialog(
            "Clear cache?",
            isPresented: $showClearConfirmation,
            titleVisibility: .visible
        ) {
            Button("Clear cache", role: .destructive) {
                clearCache()
            }

            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Temporary files will be deleted.")
        }
        .alert("Unable to clear cache", isPresented: $showClearError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Something went wrong while clearing temporary files.")
        }
    }

    private func refreshCacheSize() {
        cacheSize = CacheService.calculateCacheSize()
    }

    private func clearCache() {
        do {
            try CacheService.clearCache()
            refreshCacheSize()
        } catch {
            showClearError = true
        }
    }
}

#Preview {
    NavigationStack {
        StorageScreen()
    }
}
