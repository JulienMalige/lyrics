import Foundation

/// What the dashboard widget needs to follow a song on its own: the track, its
/// lines with their times, and where playback was at a known moment. The app
/// writes it when one of those changes (a new track, its lyrics, a pause, a
/// seek), never line by line; the widget extension turns it into a timeline.
struct LyricsSnapshot: Codable, Equatable {
    /// The widget's identity for WidgetKit: the app reloads it by this name.
    static let widgetKind = "LyricsWidget"

    /// Playback as last anchored by the sync engine; nil when nothing plays.
    var state: NowPlayingState?
    /// Synced lines, romanized as the app shows them; empty when there are none.
    var lines: [LRCLine]
    /// Shown in place of the lyrics when there are no synced lines to follow.
    var note: String?

    init(state: NowPlayingState?, lines: [LRCLine] = [], note: String? = nil) {
        // While paused, only the position matters: the moment it was read
        // changes on every report and would look like news to the widget.
        self.state = state.map { $0.isPlaying ? $0 : $0.with(capturedAt: Date(timeIntervalSinceReferenceDate: 0)) }
        self.lines = lines
        self.note = note
    }
}

/// One thing for the widget to show, from `date` until the next moment.
struct LyricsMoment: Equatable {
    var date: Date
    var title: String
    var artist: String
    var current: String
    var next: String
    var isPlaying: Bool

    static func waiting(at date: Date) -> LyricsMoment {
        LyricsMoment(date: date, title: "", artist: "", current: "♪ Waiting for music…", next: "", isPlaying: false)
    }
}

/// The whole rest of the song as dated moments, one per lyric line. WidgetKit
/// shows each at its time without waking anyone, so a song costs one reload
/// (its budget is a few dozen a day), however many lines it has.
enum LyricsTimeline {
    /// Always starts with a moment at `now`, and is sorted by date.
    static func moments(for snapshot: LyricsSnapshot?, from now: Date) -> [LyricsMoment] {
        guard let snapshot, let state = snapshot.state else { return [.waiting(at: now)] }

        func moment(at date: Date, positionMs: Int) -> LyricsMoment {
            let position = SyncEngine.position(
                atMs: positionMs, lines: snapshot.lines,
                durationMs: state.durationMs, isPlaying: state.isPlaying
            )
            return LyricsMoment(
                date: date, title: state.title, artist: state.artist,
                current: position.currentLine ?? snapshot.note ?? "♪ \(state.title)",
                next: position.nextLine ?? "",
                isPlaying: state.isPlaying
            )
        }
        func date(ofPositionMs ms: Int) -> Date {
            state.capturedAt.addingTimeInterval(Double(ms - state.positionMs) / 1000)
        }

        // The song ran out while nobody told the widget: it cannot know what plays now.
        if state.isPlaying, let duration = state.durationMs, date(ofPositionMs: duration) <= now {
            return [.waiting(at: now)]
        }

        let position = SyncEngine.extrapolatedPositionMs(anchor: state, at: now)
        var moments = [moment(at: now, positionMs: position)]
        guard state.isPlaying else { return moments }

        for line in snapshot.lines where line.timeMs > position {
            if let duration = state.durationMs, line.timeMs >= duration { break }
            moments.append(moment(at: date(ofPositionMs: line.timeMs), positionMs: line.timeMs))
        }
        // The app reloads the widget for the next song; this is for when it is not running.
        if let duration = state.durationMs {
            moments.append(.waiting(at: date(ofPositionMs: duration)))
        }
        return moments
    }
}
