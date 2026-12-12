//
//  cache_service.swift
//  max_improved
//
//  Created by Stas on 11/17/26.
//


import Foundation

struct CacheService {

    static func calculateCacheSize() -> Int64 {
        let fileManager = FileManager.default

        let directories: [URL] = [
            fileManager.urls(
                for: .cachesDirectory,
                in: .userDomainMask
            ).first,
            fileManager.temporaryDirectory
        ].compactMap { $0 }

        return directories.reduce(Int64(0)) { total, url in
            total + directorySize(at: url)
        }
    }

    static func clearCache() throws {
        let fileManager = FileManager.default

        let directories: [URL] = [
            fileManager.urls(
                for: .cachesDirectory,
                in: .userDomainMask
            ).first,
            fileManager.temporaryDirectory
        ].compactMap { $0 }

        for directory in directories {
            let contents = try fileManager.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: nil
            )

            for file in contents {
                try fileManager.removeItem(at: file)
            }
        }
    }

    private static func directorySize(at url: URL) -> Int64 {
        let fileManager = FileManager.default

        guard let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else {
            return 0
        }

        var size: Int64 = 0

        for case let fileURL as URL in enumerator {
            let values = try? fileURL.resourceValues(
                forKeys: [.fileSizeKey]
            )

            size += Int64(values?.fileSize ?? 0)
        }

        return size
    }
}

