#if os(iOS) || os(visionOS)
import UIKit

/// Observes the iOS/visionOS system clipboard for changes.
///
/// Due to iOS 16+ privacy restrictions, this observer detects clipboard
/// changes via `UIPasteboard.general.changeCount` polling and reports
/// available content types — but does **not** read actual content, which
/// would trigger the system paste permission dialog.
///
/// ## Usage
///
/// ```swift
/// let observer = IOSClipboardObserver()
/// for await event in observer.observeChanges() {
///     switch event {
///     case .changed(let types):
///         if types.hasText { showPasteButton() }
///     case .captured:
///         break // not emitted on iOS
///     }
/// }
/// ```
///
/// To read actual content, call ``readCurrentItem()`` in response to
/// an explicit user action (e.g., tapping a "Paste" button). This will
/// trigger the system paste permission dialog.
public struct IOSClipboardObserver: ClipboardChangeObserving {
    private let pollInterval: Duration

    /// Creates an iOS clipboard observer.
    ///
    /// - Parameter pollInterval: How often to check for clipboard changes.
    ///   Defaults to 1 second (longer than macOS because iOS clipboard
    ///   changes are less frequent and battery life matters more).
    public init(pollInterval: Duration = .seconds(1)) {
        self.pollInterval = pollInterval
    }

    public func observeChanges() -> AsyncStream<ClipboardEvent> {
        let interval = pollInterval
        return AsyncStream { continuation in
            let task = Task { @MainActor in
                var lastChangeCount = UIPasteboard.general.changeCount
                while !Task.isCancelled {
                    try? await Task.sleep(for: interval)
                    let pasteboard = UIPasteboard.general
                    let currentCount = pasteboard.changeCount
                    guard currentCount != lastChangeCount else { continue }
                    lastChangeCount = currentCount

                    let types = detectTypes(from: pasteboard)
                    if types.hasContent {
                        continuation.yield(.changed(types: types))
                    }
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// Reads the current clipboard content, triggering the paste dialog.
    ///
    /// Call this only in response to an explicit user action (e.g., tapping
    /// a "Paste" button). On iOS 16+, this will show the system paste
    /// permission dialog.
    ///
    /// - Returns: The clipboard content as a ``ClipItem``, or `nil` if empty.
    @MainActor
    public func readCurrentItem() -> ClipItem? {
        let pasteboard = UIPasteboard.general
        return extractItem(from: pasteboard)
    }
}

@MainActor
private func detectTypes(from pasteboard: UIPasteboard) -> DetectedContentTypes {
    DetectedContentTypes(
        hasText: pasteboard.hasStrings,
        hasURL: pasteboard.hasURLs,
        hasImage: pasteboard.hasImages
    )
}

@MainActor
private func extractItem(from pasteboard: UIPasteboard) -> ClipItem? {
    // Image
    if let image = pasteboard.image, let data = image.pngData() {
        return .image(data)
    }
    // URL
    if let url = pasteboard.url {
        return .url(url)
    }
    // Text
    if let text = pasteboard.string {
        return .text(text)
    }
    return nil
}
#endif
