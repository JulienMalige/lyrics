import SwiftUI
import WidgetKit

/// The lyrics as a small widget, for the CarPlay dashboard first (iOS 26 shows
/// any app's small widgets there: iPhone Settings › General › CarPlay › the
/// car › Widgets), and for the Home Screen and StandBy.
struct LyricsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: LyricsSnapshot.widgetKind, provider: LyricsProvider()) { entry in
            LyricsWidgetView(moment: entry.moment)
        }
        .configurationDisplayName("Lyrics")
        .description("The line being sung, with play, pause and next. Made for the CarPlay dashboard.")
        .supportedFamilies([.systemSmall])
    }
}

struct LyricsEntry: TimelineEntry {
    let moment: LyricsMoment
    var date: Date { moment.date }
}

struct LyricsProvider: TimelineProvider {
    func placeholder(in context: Context) -> LyricsEntry {
        LyricsEntry(moment: Self.sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (LyricsEntry) -> Void) {
        let now = Date()
        let waiting = LyricsMoment.waiting(at: now)
        let current = LyricsTimeline.moments(for: SnapshotStore().load(), from: now).first ?? waiting
        // The widget gallery shows what it looks like with a song on.
        completion(LyricsEntry(moment: context.isPreview && current == waiting ? Self.sample : current))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LyricsEntry>) -> Void) {
        let store = SnapshotStore()
        let now = Date()
        let moments = LyricsTimeline.moments(for: store.load(), from: now)
        store.noteDrawn(at: now)
        // The app asks for the next timeline itself, when there is news.
        completion(Timeline(entries: moments.map(LyricsEntry.init(moment:)), policy: .never))
    }

    /// Lines written for DriveVerse's demo mode, not a real song.
    private static let sample = LyricsMoment(
        date: Date(), title: "Neon Mile", artist: "Demo",
        current: "Streetlights blur to ribbons on the glass",
        next: "Radio low, the city sliding past", isPlaying: true
    )
}

private struct LyricsWidgetView: View {
    let moment: LyricsMoment
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        LyricsTile(moment: moment)
            // On its own night gradient the text is light whatever the phone's
            // appearance; without it (CarPlay, StandBy) the system decides.
            .environment(\.colorScheme, showsBackground ? .dark : colorScheme)
            .containerBackground(for: .widget) {
                LinearGradient(
                    colors: [Color(red: 0x0B / 255, green: 0x0A / 255, blue: 0x1F / 255),
                             Color(red: 0x31 / 255, green: 0x2E / 255, blue: 0x81 / 255)],
                    startPoint: .top, endPoint: .bottom
                )
            }
    }
}
