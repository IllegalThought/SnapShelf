# SnapShelf

A lightweight, on-demand screenshot shelf for macOS.

SnapShelf provides temporary screenshot storage, floating previews and native drag-and-drop without requiring a continuously running background application.

## Features

- On-demand screenshot capture using a custom keyboard shortcut.
- Floating screenshot previews.
- Menu-bar gallery containing up to 20 screenshots.
- Native drag-and-drop into compatible applications.
- Configurable screenshot expiration, defaulting to five minutes.
- Individual screenshot deletion.
- Clear All & Quit.
- Automatic termination when no screenshots or active operations remain.
- No launch-at-login service, external dependencies or network connection.

## Requirements

- macOS 15 or later.
- Apple Silicon Mac for the initial release.
- Screen Recording permission.

## Installation

1. Download the latest tested application from GitHub Releases.
2. Extract SnapShelf.app.
3. Move SnapShelf.app into Applications.
4. Open the application.
5. Grant Screen Recording permission when requested.

## Keyboard shortcut setup

1. Open the macOS Shortcuts application.
2. Create a shortcut named SnapShelf Capture.
3. Add a URL action containing `snapshelf://capture`.
4. Add an Open URLs action.
5. Enable Use as Quick Action.
6. Assign Command + Shift + 7, or another available keyboard combination.

## Usage

Press Command + Shift + 2 and select a screen region.

Drag the floating thumbnail directly into another compatible application, or open SnapShelf from the menu bar to reuse previous screenshots.

Screenshots are deleted automatically after their retention period.

Use Clear All & Quit to delete temporary screenshots and terminate SnapShelf immediately when no operation is active.

For permanent screenshots, continue using the default macOS screenshot shortcuts.

## Privacy

SnapShelf processes screenshots locally. It does not upload screenshots, monitor the clipboard continuously or record keyboard input.

Screenshots are stored temporarily on disk and removed when they expire. Copies transferred to other applications are outside SnapShelf's control.

Unexpected termination may leave temporary files that are cleaned up on the next launch.

## Building from source

Clone this repository, open SnapShelf.xcodeproj in Xcode, select the SnapShelf scheme and build the application.

## Contributing

Contributions, bug reports and feature requests are welcome through GitHub Issues and pull requests.

## License

MIT License.
