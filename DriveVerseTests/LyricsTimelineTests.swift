import Foundation
import Testing
@testable import DriveVerse

@Suite struct LyricsTimelineTests {
    private let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let lines = [
        LRCLine(timeMs: 10_000, text: "one"),
        LRCLine(timeMs: 14_000, text: "two"),
        LRCLine(timeMs: 20_500, text: "three"),
    ]

    private func state(positionMs: Int, isPlaying: Bool = true, durationMs: Int? = 30_000) -> NowPlayingState {
        NowPlayingState(
            title: "Song", artist: "Artist", album: nil, durationMs: durationMs,
            positionMs: positionMs, isPlaying: isPlaying, source: .appleMusic, capturedAt: t0
        )
    }

    @Test func everyLineLandsAtItsOwnTime() {
        let snapshot = LyricsSnapshot(state: state(positionMs: 0), lines: lines)
        let moments = LyricsTimeline.moments(for: snapshot, from: t0)
        #expect(moments.map(\.current) == ["♪ Song", "one", "two", "three", "♪ Waiting for music…"])
        #expect(moments.map { $0.date.timeIntervalSince(t0) } == [0, 10, 14, 20.5, 30])
        #expect(moments.map(\.next) == ["one", "two", "three", "", ""])
        #expect(moments.map(\.header) == ["Artist", "", "", "", ""], "the title is in the first moment, the words need the rest")
        #expect(moments.map(\.isPlaying) == [true, true, true, true, false])
    }

    /// The widget may be asked long after the app wrote the snapshot.
    @Test func aLateReloadStartsOnTheLineBeingSung() {
        let snapshot = LyricsSnapshot(state: state(positionMs: 5_000), lines: lines)
        let now = t0.addingTimeInterval(10) // 15 s into the song
        let moments = LyricsTimeline.moments(for: snapshot, from: now)
        #expect(moments.first?.date == now)
        #expect(moments.map(\.current) == ["two", "three", "♪ Waiting for music…"])
        #expect(moments.map { $0.date.timeIntervalSince(t0) } == [10, 15.5, 25])
    }

    @Test func aPauseHoldsTheLineAndPlansNothing() {
        let snapshot = LyricsSnapshot(state: state(positionMs: 14_500, isPlaying: false), lines: lines)
        let moments = LyricsTimeline.moments(for: snapshot, from: t0.addingTimeInterval(3_600))
        #expect(moments.count == 1)
        #expect(moments.first?.current == "two")
        #expect(moments.first?.isPlaying == false)
    }

    @Test func aSongThatRanOutIsNotShownAsPlaying() {
        let snapshot = LyricsSnapshot(state: state(positionMs: 5_000), lines: lines)
        let moments = LyricsTimeline.moments(for: snapshot, from: t0.addingTimeInterval(60))
        #expect(moments == [.waiting(at: t0.addingTimeInterval(60))])
    }

    @Test func withoutSyncedLinesTheNoteStandsIn() {
        let snapshot = LyricsSnapshot(state: state(positionMs: 0), note: "No lyrics for this song")
        let moments = LyricsTimeline.moments(for: snapshot, from: t0)
        #expect(moments.map(\.current) == ["No lyrics for this song", "♪ Waiting for music…"])
        #expect(moments.first?.header == "Song — Artist")
    }

    @Test func nothingPlayingWaits() {
        #expect(LyricsTimeline.moments(for: nil, from: t0) == [.waiting(at: t0)])
        #expect(LyricsTimeline.moments(for: LyricsSnapshot(state: nil), from: t0) == [.waiting(at: t0)])
    }

    @Test func anUnknownDurationPlansTheLinesAndNoEnd() {
        let snapshot = LyricsSnapshot(state: state(positionMs: 0, durationMs: nil), lines: lines)
        #expect(LyricsTimeline.moments(for: snapshot, from: t0).map(\.current) == ["♪ Song", "one", "two", "three"])
    }

    /// Some LRC files run past the track: those lines never play.
    @Test func linesAfterTheEndAreLeftOut() {
        let snapshot = LyricsSnapshot(state: state(positionMs: 0, durationMs: 15_000), lines: lines)
        let moments = LyricsTimeline.moments(for: snapshot, from: t0)
        #expect(moments.map(\.current) == ["♪ Song", "one", "two", "♪ Waiting for music…"])
        #expect(moments.map(\.date) == moments.map(\.date).sorted())
    }

    /// A pause reported again a second later is the same news: no second reload.
    @Test func pausedReportsAreEqualWhateverTheirTime() {
        let paused = state(positionMs: 14_500, isPlaying: false)
        let again = paused.with(capturedAt: t0.addingTimeInterval(1))
        #expect(LyricsSnapshot(state: paused, lines: lines) == LyricsSnapshot(state: again, lines: lines))
        let playing = state(positionMs: 14_500)
        #expect(LyricsSnapshot(state: playing) != LyricsSnapshot(state: playing.with(capturedAt: t0.addingTimeInterval(1))))
    }

    @Test func theStoreGivesBackWhatItWasGiven() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = SnapshotStore(directory: directory)
        #expect(store.load() == nil)
        let snapshot = LyricsSnapshot(state: state(positionMs: 1_234), lines: lines)
        #expect(store.save(snapshot))
        #expect(store.load() == snapshot)
    }

    /// Without its App Group (a build signed without it) the widget waits, it does not crash.
    @Test func aMissingGroupSavesNothing() {
        let store = SnapshotStore(directory: nil)
        #expect(!store.save(LyricsSnapshot(state: nil)))
        #expect(store.load() == nil)
    }
}
