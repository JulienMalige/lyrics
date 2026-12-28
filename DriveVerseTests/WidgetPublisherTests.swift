import Foundation
import Testing
@testable import DriveVerse

@MainActor
@Suite struct WidgetPublisherTests {
    private final class Sent { var snapshots: [LyricsSnapshot] = [] }

    private func snapshot(_ title: String, lines: [String] = [], isPlaying: Bool = true) -> LyricsSnapshot {
        LyricsSnapshot(
            state: NowPlayingState(
                title: title, artist: "Artist", album: nil, durationMs: 200_000, positionMs: 0,
                isPlaying: isPlaying, source: .appleMusic, capturedAt: Date(timeIntervalSinceReferenceDate: 800_000_000)
            ),
            lines: lines.enumerated().map { LRCLine(timeMs: $0.offset * 1_000, text: $0.element) }
        )
    }

    @Test func ticksWithoutNewsSendNothing() {
        let sent = Sent()
        let publisher = WidgetPublisher { sent.snapshots.append($0) }
        for _ in 0..<20 { publisher.publish(snapshot("A", lines: ["one"])) }
        #expect(sent.snapshots.count == 1)
        publisher.publish(snapshot("A", lines: ["one"], isPlaying: false))
        #expect(sent.snapshots.count == 2)
    }

    /// Cached lyrics arrive well within the grace: one reload for the song.
    @Test func aSongWhoseLyricsFollowIsSentOnce() async throws {
        let sent = Sent()
        let publisher = WidgetPublisher(grace: 0.2) { sent.snapshots.append($0) }
        publisher.publish(snapshot("B"), lyricsLoading: true)
        #expect(sent.snapshots.isEmpty)
        publisher.publish(snapshot("B", lines: ["one"]))
        try await Task.sleep(for: .milliseconds(400))
        #expect(sent.snapshots == [snapshot("B", lines: ["one"])])
    }

    /// On a slow network the title still changes with the song, once.
    @Test func slowLyricsDoNotHoldTheTitleForLong() async throws {
        let sent = Sent()
        let publisher = WidgetPublisher(grace: 0.05) { sent.snapshots.append($0) }
        for _ in 0..<5 { publisher.publish(snapshot("C"), lyricsLoading: true) }
        try await Task.sleep(for: .milliseconds(300))
        #expect(sent.snapshots == [snapshot("C")])
    }

    /// A button's intent returns as soon as it flushed: nothing may be left behind.
    @Test func flushSendsTheHeldSnapshotOnce() async throws {
        let sent = Sent()
        let publisher = WidgetPublisher(grace: 0.05) { sent.snapshots.append($0) }
        publisher.publish(snapshot("D"), lyricsLoading: true)
        publisher.flush()
        publisher.flush()
        try await Task.sleep(for: .milliseconds(200))
        #expect(sent.snapshots == [snapshot("D")])
    }
}
