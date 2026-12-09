import Foundation
import AppKit
import ImageIO

final class TemporaryStorage {

    let directory: URL

    init() throws {

        directory = FileManager.default
            .temporaryDirectory
            .appendingPathComponent(
                "SnapShelf",
                isDirectory: true
            )

        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true,
            attributes: [
                .posixPermissions: 0o700
            ]
        )
    }

    func newFileURL() -> URL {

        directory.appendingPathComponent(
            "Screenshot-\(UUID().uuidString).png"
        )
    }

    func delete(_ url: URL) throws {

        if FileManager.default.fileExists(
            atPath: url.path
        ) {
            try FileManager.default.removeItem(at: url)
        }
    }

    func cleanStaleFiles() throws {

        let files = try FileManager.default
            .contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: nil
            )

        for file in files where
            file.lastPathComponent.hasPrefix("Screenshot-") &&
            file.pathExtension == "png" {

            try delete(file)
        }
    }

    func thumbnail(from url: URL) -> NSImage? {

        guard let source = CGImageSourceCreateWithURL(
            url as CFURL,
            nil
        ) else {
            return nil
        }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 360,
            kCGImageSourceShouldCacheImmediately: true
        ]

        guard let image = CGImageSourceCreateThumbnailAtIndex(
            source,
            0,
            options as CFDictionary
        ) else {
            return nil
        }

        return NSImage(cgImage: image, size: .zero)
    }
}
