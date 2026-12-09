
import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    private var controller: ShelfController?

    private var pendingCapture = false

    func applicationDidFinishLaunching(
        _ notification: Notification
    ) {

        NSApp.setActivationPolicy(.accessory)

        do {

            let storage = try TemporaryStorage()

            try storage.cleanStaleFiles()

            let shelf = ShelfController(
                storage: storage
            )

            controller = shelf

            NSWorkspace.shared.notificationCenter
                .addObserver(
                    self,
                    selector: #selector(handleWake(_:)),
                    name: NSWorkspace.didWakeNotification,
                    object: nil
                )

            if pendingCapture {

                pendingCapture = false

                shelf.requestCapture()

            } else {

                // Direct opening from Finder allows setup.
                shelf.showGallery()
            }

        } catch {

            let alert = NSAlert(error: error)
            alert.runModal()

            NSApp.terminate(nil)
        }
    }

    func application(
        _ application: NSApplication,
        open urls: [URL]
    ) {

        guard urls.contains(where: {
            $0.scheme == "snapshelf" &&
            $0.host == "capture"
        }) else {
            return
        }

        if let controller {

            controller.requestCapture()

        } else {

            pendingCapture = true
        }
    }

    @objc private func handleWake(
        _ notification: Notification
    ) {

        controller?.expireScreenshots()
    }

    func applicationWillTerminate(
        _ notification: Notification
    ) {

        NSWorkspace.shared.notificationCenter
            .removeObserver(self)

        controller?.cleanup()
    }
}
