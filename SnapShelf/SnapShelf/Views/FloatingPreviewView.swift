
import SwiftUI

struct FloatingPreviewView: View {

    let item: ScreenshotItem

    @ObservedObject var controller: ShelfController

    var body: some View {

        VStack(alignment: .leading, spacing: 8) {

            HStack {

                Image(systemName: "checkmark.circle")
                    .foregroundStyle(.green)

                Text("Screenshot captured")
                    .font(.caption.weight(.medium))

                Spacer()

                Button {
                    controller.hidePreview()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption)
                }
                .buttonStyle(.plain)
            }

            DraggableScreenshot(
                item: item,
                controller: controller
            )
            .frame(width: 216, height: 110)
            .background(
                Color.primary.opacity(0.04)
            )
            .clipShape(
                RoundedRectangle(cornerRadius: 6)
            )
            .clipped()
            HStack {

                Text("Drag to use")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                TimelineView(
                    .periodic(from: .now, by: 1)
                ) { context in

                    Text(
                        item.remainingTime(at: context.date)
                    )
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                }
            }
        }
        .padding(12)
        .frame(width: 240, height: 184)
        .background(
            .regularMaterial,
            in: RoundedRectangle(cornerRadius: 12)
        )
        .onHover { hovering in
            controller.previewHover(hovering)
        }
    }
}
