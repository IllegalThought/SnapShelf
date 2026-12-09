
import SwiftUI

struct ShelfView: View {

    @ObservedObject var controller: ShelfController

    private let columns = [
        GridItem(.fixed(112), spacing: 10),
        GridItem(.fixed(112), spacing: 10),
        GridItem(.fixed(112), spacing: 10)
    ]
    var body: some View {

        VStack(alignment: .leading, spacing: 12) {

            HStack {

                Image(systemName: "camera.viewfinder")

                Text("SnapShelf")
                    .font(.headline)

                Spacer()

                Text("\(controller.items.count)/20")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Button {
                    controller.editingSettings.toggle()

                    if !controller.editingSettings {
                        controller.quitIfIdle()
                    }
                } label: {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(.plain)
            }

            Divider()

            if controller.editingSettings {

                settingsContent

            } else if controller.items.isEmpty {

                emptyContent

            } else {

                ScrollView {

                    LazyVGrid(
                        columns: columns,
                        spacing: 10
                    ) {

                        ForEach(controller.items) { item in

                            screenshotTile(item)
                        }
                    }
                }
            }

            Spacer(minLength: 0)

            if let error = controller.lastError {

                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .lineLimit(2)
            }

            Divider()

            HStack {

                Button("Capture") {
                    controller.requestCapture()
                }

                Spacer()

                Button(
                    "Clear All & Quit",
                    role: .destructive
                ) {
                    controller.clearAllAndQuit()
                }
            }
        }
        .padding(14)
        .frame(width: 390, height: 380)
        .background(
            .regularMaterial,
            in: RoundedRectangle(cornerRadius: 13)
        )
    }

    private var emptyContent: some View {

        VStack(spacing: 12) {

            Image(systemName: "photo.on.rectangle")
                .font(.system(size: 32))
                .foregroundStyle(.secondary)

            Text("No screenshots")
                .font(.headline)

            Text("Press ⌘ ⇧ 2 to capture")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
    }

    private var settingsContent: some View {

        VStack(alignment: .leading, spacing: 16) {

            Text("Settings")
                .font(.headline)

            Picker(
                "Delete screenshots after",
                selection: $controller.retentionMinutes
            ) {

                ForEach(
                    [1, 3, 5, 10, 15, 30],
                    id: \.self
                ) { minutes in

                    Text("\(minutes) min")
                        .tag(minutes)
                }
            }

            LabeledContent("Maximum screenshots") {
                Text("20")
            }

            LabeledContent("Capture shortcut") {
                Text("⌘ ⇧ 2")
            }

            LabeledContent("Launch at login") {
                Text("Disabled")
            }

            Text(
                "Retention changes apply to new screenshots. " +
                "SnapShelf quits automatically when the shelf is empty."
            )
            .font(.caption)
            .foregroundStyle(.secondary)

            Spacer()
        }
    }

    
    private func screenshotTile(
        _ item: ScreenshotItem
    ) -> some View {

        VStack(spacing: 6) {

            DraggableScreenshot(
                item: item,
                controller: controller
            )
            .frame(width: 98, height: 76)
            .background(
                Color.primary.opacity(0.04)
            )
            .clipShape(
                RoundedRectangle(cornerRadius: 6)
            )
            .clipped()

            HStack {

                TimelineView(
                    .periodic(from: .now, by: 1)
                ) { context in

                    Text(
                        item.remainingTime(
                            at: context.date
                        )
                    )
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                Button {

                    controller.remove(item)

                } label: {

                    Image(systemName: "xmark.circle")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .frame(width: 98)
        }
        .padding(7)
        .frame(width: 112, height: 112)
        .background(
            Color.primary.opacity(0.05),
            in: RoundedRectangle(cornerRadius: 8)
        )
        .clipped()
    }

}
