import Foundation
import AppKit

struct ScreenshotItem: Identifiable {

    let id = UUID()
    let fileURL: URL
    let thumbnail: NSImage

    let capturedAt: Date
    let expiresAt: Date

    var isExpired: Bool {
        Date() >= expiresAt
    }

    func remainingTime(at date: Date) -> String {

        let seconds = max(
            0,
            Int(ceil(expiresAt.timeIntervalSince(date)))
        )

        return String(
            format: "%d:%02d",
            seconds / 60,
            seconds % 60
        )
    }
}
