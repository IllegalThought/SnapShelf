
import AppKit
import SwiftUI

struct DraggableScreenshot: NSViewRepresentable {

    let item: ScreenshotItem

    @ObservedObject var controller: ShelfController

    func makeNSView(context: Context) -> DragImageView {

        let view = DragImageView()

        view.imageScaling = .scaleProportionallyUpOrDown
        view.imageAlignment = .alignCenter

        view.setContentHuggingPriority(
            .defaultLow,
            for: .horizontal
        )

        view.setContentHuggingPriority(
            .defaultLow,
            for: .vertical
        )

        view.setContentCompressionResistancePriority(
            .defaultLow,
            for: .horizontal
        )

        view.setContentCompressionResistancePriority(
            .defaultLow,
            for: .vertical
        )

        view.wantsLayer = true
        view.layer?.masksToBounds = true

        configure(view)

        return view
    }
    func updateNSView(
        _ nsView: DragImageView,
        context: Context
    ) {
        configure(nsView)
    }

    private func configure(_ view: DragImageView) {

        view.image = item.thumbnail
        view.imageScaling = .scaleProportionallyUpOrDown

        view.item = item

        view.onStart = { [weak controller] item, source in

            controller?.beginDrag(
                item,
                source: source
            ) ?? false
        }

        view.onEnd = { [weak controller] url in
            controller?.endDrag(at: url)
        }
    }
}

final class DragImageView: NSImageView, NSDraggingSource {
    
    override var intrinsicContentSize: NSSize {
        NSSize(
            width: NSView.noIntrinsicMetric,
            height: NSView.noIntrinsicMetric
        )
    }

    var item: ScreenshotItem?

    var onStart: ((ScreenshotItem, NSView) -> Bool)?
    var onEnd: ((URL) -> Void)?

    private var activeURL: URL?

    override func acceptsFirstMouse(
        for event: NSEvent?
    ) -> Bool {
        true
    }

    override func mouseDown(with event: NSEvent) {
        // Wait for a drag gesture.
    }

    override func mouseDragged(with event: NSEvent) {

        guard activeURL == nil,
              let item,
              !item.isExpired,
              onStart?(item, self) == true else {
            return
        }

        activeURL = item.fileURL

        let draggingItem = NSDraggingItem(
            pasteboardWriter: item.fileURL as NSURL
        )

        draggingItem.setDraggingFrame(
            bounds,
            contents: item.thumbnail
        )

        beginDraggingSession(
            with: [draggingItem],
            event: event,
            source: self
        )
    }

    func draggingSession(
        _ session: NSDraggingSession,
        sourceOperationMaskFor context: NSDraggingContext
    ) -> NSDragOperation {

        return .copy
    }

    func draggingSession(
        _ session: NSDraggingSession,
        endedAt screenPoint: NSPoint,
        operation: NSDragOperation
    ) {

        guard let url = activeURL else {
            return
        }

        activeURL = nil

        onEnd?(url)
    }
}
