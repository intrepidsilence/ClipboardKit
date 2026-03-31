import Foundation
import Testing
@testable import ClipboardKit

@Suite("ClipboardKit")
struct ClipboardKitTests {
    // MARK: - ClipItem

    @Test("ClipItem text case preserves content")
    func textItemPreservesContent() {
        let item = ClipItem.text("hello")
        #expect(item == .text("hello"))
    }

    @Test("ClipItem url case preserves URL")
    func urlItemPreservesURL() {
        let url = URL(string: "https://example.com")!
        #expect(ClipItem.url(url) == .url(url))
    }

    @Test("ClipItem image case preserves data")
    func imageItemPreservesData() {
        let data = Data([0x89, 0x50, 0x4E, 0x47])
        #expect(ClipItem.image(data) == .image(data))
    }

    @Test("ClipItem rich case preserves both fields")
    func richItemPreservesBoth() {
        let rtf = Data("rtf content".utf8)
        let item = ClipItem.rich(attributedText: rtf, plainText: "plain")
        #expect(item == .rich(attributedText: rtf, plainText: "plain"))
    }

    @Test("ClipItem equality distinguishes cases")
    func equalityDistinguishesCases() {
        #expect(ClipItem.text("a") != ClipItem.text("b"))
        let url = URL(string: "https://example.com")!
        #expect(ClipItem.text("https://example.com") != ClipItem.url(url))
    }

    // MARK: - ClipboardObserving

    @Test("AsyncStream from observer yields items in order")
    func observerYieldsItems() async {
        struct InlineObserver: ClipboardObserving {
            func observe() -> AsyncStream<ClipItem> {
                AsyncStream { continuation in
                    continuation.yield(.text("first"))
                    continuation.yield(.text("second"))
                    continuation.finish()
                }
            }
        }

        var items: [ClipItem] = []
        for await item in InlineObserver().observe() {
            items.append(item)
        }
        #expect(items == [.text("first"), .text("second")])
    }

    @Test("Observer stream terminates on finish")
    func observerStreamTerminates() async {
        struct EmptyObserver: ClipboardObserving {
            func observe() -> AsyncStream<ClipItem> {
                AsyncStream { $0.finish() }
            }
        }

        var count = 0
        for await _ in EmptyObserver().observe() {
            count += 1
        }
        #expect(count == 0)
    }

    // MARK: - DetectedContentTypes

    @Test("DetectedContentTypes hasContent reflects fields")
    func detectedContentTypesHasContent() {
        let empty = DetectedContentTypes()
        #expect(!empty.hasContent)

        let withText = DetectedContentTypes(hasText: true)
        #expect(withText.hasContent)

        let withImage = DetectedContentTypes(hasImage: true)
        #expect(withImage.hasContent)
    }

    // MARK: - ClipboardEvent

    @Test("ClipboardEvent.captured wraps ClipItem")
    func capturedEventWrapsItem() {
        let event = ClipboardEvent.captured(.text("hello"))
        if case .captured(let item) = event {
            #expect(item == .text("hello"))
        } else {
            Issue.record("Expected .captured case")
        }
    }

    @Test("ClipboardEvent.changed carries types")
    func changedEventCarriesTypes() {
        let types = DetectedContentTypes(
            hasText: true, hasURL: false, hasImage: true
        )
        let event = ClipboardEvent.changed(types: types)
        if case .changed(let detected) = event {
            #expect(detected.hasText)
            #expect(!detected.hasURL)
            #expect(detected.hasImage)
        } else {
            Issue.record("Expected .changed case")
        }
    }

    // MARK: - ClipboardChangeObserving

    @Test("ClipboardChangeObserving stream yields events")
    func changeObservingYieldsEvents() async {
        struct InlineChangeObserver: ClipboardChangeObserving {
            func observeChanges() -> AsyncStream<ClipboardEvent> {
                AsyncStream { continuation in
                    let types = DetectedContentTypes(hasText: true)
                    continuation.yield(.changed(types: types))
                    continuation.finish()
                }
            }
        }

        var count = 0
        for await _ in InlineChangeObserver().observeChanges() {
            count += 1
        }
        #expect(count == 1)
    }
}
