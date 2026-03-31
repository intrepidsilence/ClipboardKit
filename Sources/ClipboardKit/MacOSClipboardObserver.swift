#if os(macOS)
import AppKit

/// Observes the macOS system clipboard by polling `NSPasteboard.general.changeCount`.
///
/// Emits `ClipItem` values through an `AsyncStream` whenever the clipboard content changes.
/// The default poll interval is 250ms, ensuring detection within the 500ms target.
public struct MacOSClipboardObserver: ClipboardObserving {
    private let pollInterval: Duration

    public init(pollInterval: Duration = .milliseconds(250)) {
        self.pollInterval = pollInterval
    }

    public func observe() -> AsyncStream<ClipItem> {
        let interval = pollInterval
        return AsyncStream { continuation in
            let task = Task { @MainActor in
                var lastChangeCount = NSPasteboard.general.changeCount
                while !Task.isCancelled {
                    try? await Task.sleep(for: interval)
                    let pasteboard = NSPasteboard.general
                    let currentCount = pasteboard.changeCount
                    guard currentCount != lastChangeCount else { continue }
                    lastChangeCount = currentCount
                    if let item = extractItem(from: pasteboard) {
                        continuation.yield(item)
                    }
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}

@MainActor
private func extractItem(from pasteboard: NSPasteboard) -> ClipItem? {
    // Image data — most specific, only present for actual images
    if let tiffData = pasteboard.data(forType: .tiff) {
        return .image(tiffData)
    }
    if let pngData = pasteboard.data(forType: .png) {
        return .image(pngData)
    }

    // Text-based content
    guard let text = pasteboard.string(forType: .string) else {
        return nil
    }

    // URL detection
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    if let url = URL(string: trimmed),
       let scheme = url.scheme?.lowercased(),
       ["http", "https", "ftp", "ssh", "file"].contains(scheme) {
        return .url(url)
    }

    // Rich text (RTF data present alongside plain text)
    if let rtfData = pasteboard.data(forType: .rtf) {
        return .rich(attributedText: rtfData, plainText: text)
    }

    // Plain text fallback
    return .text(text)
}
#endif
