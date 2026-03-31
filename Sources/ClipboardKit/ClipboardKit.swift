import Foundation

/// ClipboardKit — Unified clipboard observation APIs for Apple platforms.
///
/// Provides a cross-platform abstraction over `NSPasteboard` (macOS) and
/// `UIPasteboard` (iOS/visionOS) with a reactive observation interface.
///
/// ## Platform Differences
///
/// - **macOS**: Clipboard reads are silent. `MacOSClipboardObserver` polls
///   `NSPasteboard.general.changeCount` and reads content automatically.
/// - **iOS 16+**: Reading clipboard content triggers a system paste permission
///   dialog. `IOSClipboardObserver` detects changes silently via `changeCount`
///   but emits ``ClipboardEvent/changed(types:)`` instead of reading content.
///   The app must request an explicit user paste action to read content.
///
/// ## Quick Start
///
/// ```swift
/// #if os(macOS)
/// let observer = MacOSClipboardObserver()
/// for await item in observer.observe() {
///     print("Copied: \(item)")
/// }
/// #elseif os(iOS)
/// let observer = IOSClipboardObserver()
/// for await event in observer.observeChanges() {
///     // Show "new clipboard content" indicator; read on user tap
/// }
/// #endif
/// ```

// MARK: - Content Types

/// The type of content captured from the system clipboard.
public enum ClipItem: Sendable, Equatable {
    /// Plain text content.
    case text(String)
    /// A URL.
    case url(URL)
    /// Image data (PNG or TIFF bytes).
    case image(Data)
    /// Rich text with an RTF representation and plain text fallback.
    case rich(attributedText: Data, plainText: String)
}

/// Content types that can be detected on the clipboard without reading.
///
/// Used by ``IOSClipboardObserver`` on iOS 16+ where reading content
/// triggers a paste permission dialog but detecting types does not.
public struct DetectedContentTypes: Sendable, Equatable {
    /// Whether text content is available.
    public var hasText: Bool
    /// Whether a URL is available.
    public var hasURL: Bool
    /// Whether image data is available.
    public var hasImage: Bool
    /// Whether any content is available.
    public var hasContent: Bool {
        hasText || hasURL || hasImage
    }

    public init(hasText: Bool = false, hasURL: Bool = false, hasImage: Bool = false) {
        self.hasText = hasText
        self.hasURL = hasURL
        self.hasImage = hasImage
    }
}

/// An event emitted by clipboard observers.
///
/// On macOS, observers emit ``captured(_:)`` with full content.
/// On iOS, observers emit ``changed(types:)`` because reading content
/// requires user consent via the system paste dialog.
public enum ClipboardEvent: Sendable {
    /// Full content was captured (macOS — silent reads allowed).
    case captured(ClipItem)
    /// Clipboard changed; content types detected but not yet read (iOS).
    case changed(types: DetectedContentTypes)
}

// MARK: - Observer Protocols

/// A clipboard observer that monitors system pasteboard changes.
///
/// Implementations should poll the system pasteboard and yield new items
/// as they appear. On macOS, content is read directly. On iOS, use
/// ``ClipboardChangeObserving`` instead.
public protocol ClipboardObserving: Sendable {
    /// Begins observing clipboard changes. Yields new items as they appear.
    func observe() -> AsyncStream<ClipItem>
}

/// A clipboard observer that detects changes without reading content.
///
/// Used on iOS 16+ where reading clipboard content triggers a system
/// paste permission dialog. Observers conforming to this protocol emit
/// ``ClipboardEvent`` values that indicate content type availability
/// without accessing the actual content.
public protocol ClipboardChangeObserving: Sendable {
    /// Begins observing clipboard changes. Yields events when content changes.
    func observeChanges() -> AsyncStream<ClipboardEvent>
}
