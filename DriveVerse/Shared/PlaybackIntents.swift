import AppIntents

enum PlaybackCommand {
    case play, pause, next
}

/// The dashboard widget's buttons. An AudioPlaybackIntent runs in the app's
/// process (iOS launches it in the background if it is not running), never in
/// the widget extension, which only needs the types to put them on buttons.
///
/// Play and pause are two intents rather than a toggle: a tap does what the
/// button showed, even if the widget was behind. ▶ on a widget that missed a
/// song change leaves the music playing and brings the lyrics back in step.
struct PlayMusicIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "Play"
    static let description = IntentDescription("Plays Apple Music and shows its lyrics.")
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
#if os(iOS) && !LYRICS_WIDGETS
        await AppModel.shared.control(.play)
#endif
        return .result()
    }
}

struct PauseMusicIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "Pause"
    static let description = IntentDescription("Pauses Apple Music.")
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
#if os(iOS) && !LYRICS_WIDGETS
        await AppModel.shared.control(.pause)
#endif
        return .result()
    }
}

struct NextTrackIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "Next Song"
    static let description = IntentDescription("Skips to the next song in Apple Music.")
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
#if os(iOS) && !LYRICS_WIDGETS
        await AppModel.shared.control(.next)
#endif
        return .result()
    }
}
