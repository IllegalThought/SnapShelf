
import AppKit
import SwiftUI
import Combine
import CoreGraphics

@MainActor
final class ShelfController: NSObject, ObservableObject {

    @Published private(set) var items: [ScreenshotItem] = []
    @Published private(set) var isCapturing = false
    @Published var lastError: String?

    @Published var retentionMinutes: Int {
        didSet {
            UserDefaults.standard.set(
                retentionMinutes,
                forKey: "retentionMinutes"
            )
        }
    }

    @Published var editingSettings = false

    private let storage: TemporaryStorage
    private let captureService = CaptureService()

    private var statusItem: NSStatusItem!
    private var galleryPanel: NSPanel?
    private var previewPanel: NSPanel?
    private var previewItemID: UUID?

    private var expirationTimer: Timer?
    private var previewTimer: Timer?

    private var pendingDeletion: Set<URL> = []

    private var activeDrags: [URL: NSView] = [:]

    private var allowAutoQuit = false

    let maximumScreenshots = 20

    init(storage: TemporaryStorage) {

        self.storage = storage

        let saved = UserDefaults.standard.integer(
            forKey: "retentionMinutes"
        )

        retentionMinutes = [1, 3, 5, 10, 15, 30]
            .contains(saved) ? saved : 5

        super.init()

        configureMenuBar()
    }

    // MARK: Capture

    func requestCapture() {

        guard !isCapturing,
              activeDrags.isEmpty else {
            return
        }

        allowAutoQuit = true
        isCapturing = true
        lastError = nil

        hideGallery()
        hidePreview()


        let hasPermission =
            CGPreflightScreenCaptureAccess() ||
            CGRequestScreenCaptureAccess()

        guard hasPermission else {

            isCapturing = false

            lastError =
                "Screen recording permission is required. " +
                "Enable SnapShelf in System Settings, " +
                "then quit and relaunch the application."

            NSLog("SnapShelf: Screen recording access not granted.")

            quitIfIdle()
            return
        }

        NSLog("SnapShelf: Screen recording access granted.")

        let url = storage.newFileURL()

        Task { @MainActor [weak self] in

            guard let self else { return }

            defer {
                self.isCapturing = false
                self.scheduleExpiration()
                self.quitIfIdle()
            }

            do {

                // Allow the shelf windows to disappear.
                try await Task.sleep(
                    nanoseconds: 150_000_000
                )

                let success = try await captureService.capture(
                    to: url
                )

                guard success else {
                    deleteFile(url)
                    return
                }

                guard let thumbnail = storage.thumbnail(
                    from: url
                ) else {
                    deleteFile(url)
                    showAlert(
                        "Capture failed",
                        message: "Could not generate screenshot preview."
                    )
                    return
                }

                let now = Date()

                let item = ScreenshotItem(
                    fileURL: url,
                    thumbnail: thumbnail,
                    capturedAt: now,
                    expiresAt: now.addingTimeInterval(
                        Double(retentionMinutes * 60)
                    )
                )

                items.insert(item, at: 0)

                while items.count > maximumScreenshots {
                    let oldest = items.removeLast()
                    deleteFile(oldest.fileURL)
                }

                updateMenuBar()
                showPreview(item)

            } catch {

                deleteFile(url)

                showAlert(
                    "Capture failed",
                    message: error.localizedDescription
                )
            }
        }
    }

    // MARK: Deletion

    func remove(_ item: ScreenshotItem) {

        items.removeAll { $0.id == item.id }

        deleteFile(item.fileURL)

        if previewItemID == item.id,
           activeDrags[item.fileURL] == nil {
            hidePreview()
        }

        updateMenuBar()
        scheduleExpiration()
        quitIfIdle()
    }

    func clearAll() {

        let previousItems = items

        items.removeAll()

        for item in previousItems {
            deleteFile(item.fileURL)
        }

        hidePreview()
        updateMenuBar()
        scheduleExpiration()
        quitIfIdle()
    }

    func clearAllAndQuit() {

        editingSettings = false
        allowAutoQuit = true

        clearAll()
        quitIfIdle()
    }

    private func deleteFile(_ url: URL) {

        // Never delete a file during an active drag.
        guard activeDrags[url] == nil else {
            pendingDeletion.insert(url)
            return
        }

        do {
            try storage.delete(url)
            pendingDeletion.remove(url)
        } catch {
            pendingDeletion.insert(url)
            lastError = error.localizedDescription
        }
    }

    // MARK: Expiration

    func expireScreenshots() {

        let now = Date()

        let expired = items.filter {
            $0.expiresAt <= now
        }

        items.removeAll {
            $0.expiresAt <= now
        }

        for item in expired {

            deleteFile(item.fileURL)

            if previewItemID == item.id,
               activeDrags[item.fileURL] == nil {
                hidePreview()
            }
        }

        for url in Array(pendingDeletion) {
            deleteFile(url)
        }

        updateMenuBar()
        scheduleExpiration()
        quitIfIdle()
    }

    private func scheduleExpiration() {

        expirationTimer?.invalidate()
        expirationTimer = nil

        var delay = items
            .map(\.expiresAt)
            .min()
            .map {
                max(0.1, $0.timeIntervalSinceNow)
            }

        let retryNeeded = pendingDeletion.contains {
            activeDrags[$0] == nil
        }

        if retryNeeded {
            delay = min(delay ?? 3, 3)
        }

        guard let delay else {
            return
        }

        let timer = Timer(
            timeInterval: delay,
            repeats: false
        ) { [weak self] _ in

            Task { @MainActor [weak self] in
                self?.expireScreenshots()
            }
        }

        timer.tolerance = 0.1

        RunLoop.main.add(timer, forMode: .common)

        expirationTimer = timer
    }

    // MARK: Drag lifecycle

    func beginDrag(
        _ item: ScreenshotItem,
        source: NSView
    ) -> Bool {

        guard !item.isExpired,
              items.contains(where: { $0.id == item.id }),
              activeDrags.isEmpty,
              FileManager.default.fileExists(
                  atPath: item.fileURL.path
              ) else {
            return false
        }

        activeDrags[item.fileURL] = source

        previewTimer?.invalidate()
        previewTimer = nil

        return true
    }

    func endDrag(at url: URL) {

        activeDrags.removeValue(forKey: url)

        if pendingDeletion.contains(url) {
            deleteFile(url)
        }

        hidePreview()
        expireScreenshots()
    }

    // MARK: Menu bar

    private func configureMenuBar() {

        statusItem = NSStatusBar.system.statusItem(
            withLength: NSStatusItem.variableLength
        )

        statusItem.button?.target = self
        statusItem.button?.action = #selector(toggleGallery)

        updateMenuBar()
    }

    private func updateMenuBar() {

        statusItem.button?.image = NSImage(
            systemSymbolName: "camera.viewfinder",
            accessibilityDescription: "SnapShelf"
        )

        statusItem.button?.imagePosition = .imageLeft

        statusItem.button?.title = items.isEmpty
            ? ""
            : " \(items.count)"
    }

    @objc func toggleGallery() {

        if galleryPanel?.isVisible == true {

            hideGallery()
            allowAutoQuit = true
            quitIfIdle()

        } else {
            showGallery()
        }
    }

    func showGallery() {

        guard !isCapturing else { return }

        hidePreview()

        let panel = makePanel(
            width: 390,
            height: 380
        )

        panel.contentView = NSHostingView(
            rootView: ShelfView(controller: self)
        )

        position(panel)

        galleryPanel = panel
        panel.orderFrontRegardless()
    }

    private func hideGallery() {

        galleryPanel?.orderOut(nil)
        galleryPanel?.contentView = nil
        galleryPanel = nil

        editingSettings = false
    }

    // MARK: Floating preview

    private func showPreview(_ item: ScreenshotItem) {

        hidePreview()

        let panel = makePanel(
            width: 240,
            height: 184
        )

        panel.contentView = NSHostingView(
            rootView: FloatingPreviewView(
                item: item,
                controller: self
            )
        )

        position(panel)

        previewPanel = panel
        previewItemID = item.id

        panel.orderFrontRegardless()

        schedulePreviewDismissal()
    }

    func previewHover(_ hovering: Bool) {

        previewTimer?.invalidate()
        previewTimer = nil

        if !hovering,
           activeDrags.isEmpty,
           previewPanel != nil {
            schedulePreviewDismissal()
        }
    }

    private func schedulePreviewDismissal() {

        previewTimer?.invalidate()

        let timer = Timer(
            timeInterval: 4,
            repeats: false
        ) { [weak self] _ in

            Task { @MainActor [weak self] in

                guard let self,
                      self.activeDrags.isEmpty else {
                    return
                }

                self.hidePreview()
            }
        }

        RunLoop.main.add(timer, forMode: .common)

        previewTimer = timer
    }

    func hidePreview() {

        previewTimer?.invalidate()
        previewTimer = nil

        previewPanel?.orderOut(nil)
        previewPanel?.contentView = nil
        previewPanel = nil

        previewItemID = nil
    }

    // MARK: Panel helpers

    private func makePanel(
        width: CGFloat,
        height: CGFloat
    ) -> NSPanel {

        let panel = ShelfPanel(
            contentRect: NSRect(
                x: 0, y: 0,
                width: width,
                height: height
            ),
            styleMask: [
                .borderless,
                .nonactivatingPanel
            ],
            backing: .buffered,
            defer: false
        )

        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.level = .floating

        panel.collectionBehavior = [
            .moveToActiveSpace,
            .fullScreenAuxiliary
        ]

        return panel
    }

    private func position(_ panel: NSPanel) {

        guard let button = statusItem.button,
              let window = button.window,
              let screen = window.screen ?? NSScreen.main else {
            panel.center()
            return
        }

        let anchor = window.convertToScreen(
            button.convert(button.bounds, to: nil)
        )

        let visible = screen.visibleFrame

        let x = max(
            visible.minX,
            min(
                anchor.maxX - panel.frame.width,
                visible.maxX - panel.frame.width
            )
        )

        let y = max(
            visible.minY,
            anchor.minY - panel.frame.height - 8
        )

        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    // MARK: Lifecycle

    func quitIfIdle() {

        guard allowAutoQuit,
              items.isEmpty,
              !isCapturing,
              !editingSettings,
              activeDrags.isEmpty,
              pendingDeletion.isEmpty else {
            return
        }

        NSApp.terminate(nil)
    }

    func cleanup() {

        expirationTimer?.invalidate()
        previewTimer?.invalidate()

        captureService.cancel()

        hidePreview()
        hideGallery()

        do {
            try storage.cleanStaleFiles()
        } catch {
            NSLog(
                "SnapShelf cleanup failed: %@",
                error.localizedDescription
            )
        }

        items.removeAll()

        if let statusItem {
            NSStatusBar.system.removeStatusItem(statusItem)
        }
    }

    private func showAlert(
        _ title: String,
        message: String
    ) {

        let alert = NSAlert()

        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}

final class ShelfPanel: NSPanel {

    override var canBecomeKey: Bool {
        true
    }

    override var canBecomeMain: Bool {
        false
    }
}
