import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem?
    private var pendingCapture = false
    private var initialized = false

    func applicationDidFinishLaunching(
        _ notification: Notification
    ) {
        NSApp.setActivationPolicy(.accessory)

        let item = NSStatusBar.system.statusItem(
            withLength: NSStatusItem.variableLength
        )

        item.button?.image = NSImage(
            systemSymbolName: "camera.viewfinder",
            accessibilityDescription: "SnapShelf"
        )

        let menu = NSMenu()

        menu.addItem(
            NSMenuItem(
                title: "Quit SnapShelf",
                action: #selector(NSApplication.terminate(_:)),
                keyEquivalent: "q"
            )
        )

        item.menu = menu
        statusItem = item
        initialized = true

        if pendingCapture {
            pendingCapture = false
            handleCapture()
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

        if initialized {
            handleCapture()
        } else {
            pendingCapture = true
        }
    }

    private func handleCapture() {
        print("SnapShelf capture request received")
        statusItem?.button?.title = " Ready"
    }
}
