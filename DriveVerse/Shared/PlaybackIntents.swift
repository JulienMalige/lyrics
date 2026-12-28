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
///
/// No text here may name the Music app in full: Apple refuses a build whose
/// intents say "apple" (scripts/check-intents.mjs).
struct PlayMusicIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "Play"
    static let description = IntentDescription("Plays the music and shows its lyrics.")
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
    static let description = IntentDescription("Pauses the music.")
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
    static let description = IntentDescription("Skips to the next song.")
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
#if os(iOS) && !LYRICS_WIDGETS
        await AppModel.shared.control(.next)
#endif
        return .result()
    }
}
