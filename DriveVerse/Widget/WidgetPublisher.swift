import Foundation
#if os(iOS)
import WidgetKit
#endif

/// Hands the dashboard widget a new snapshot when there is news, and asks for
/// one reload each time. The pipeline calls it on every tick; the same
/// snapshot twice is no news.
///
/// A new song is held back for a moment, because its lyrics usually follow at
/// once (from the cache, or one request): one reload with the words instead of
/// one without and one with. WidgetKit's daily budget is a few dozen.
@MainActor
final class WidgetPublisher {
    nonisolated static let lyricsGrace: TimeInterval = 1.5

    private let grace: TimeInterval
    private let send: (LyricsSnapshot) -> Void
    private var latest: LyricsSnapshot?
    private var held: Task<Void, Never>?
    /// When a reload was last asked for (Settings shows it).
    private(set) var lastSent: Date?

    init(grace: TimeInterval = WidgetPublisher.lyricsGrace, send: @escaping (LyricsSnapshot) -> Void) {
        self.grace = grace
        self.send = send
    }

#if os(iOS)
    /// Writes to the App Group, then has WidgetKit read it.
    convenience init() {
        let store = SnapshotStore()
        self.init { snapshot in
            store.save(snapshot)
            WidgetCenter.shared.reloadTimelines(ofKind: LyricsSnapshot.widgetKind)
        }
    }
#endif

    func publish(_ snapshot: LyricsSnapshot, lyricsLoading: Bool = false) {
        guard snapshot != latest else { return }
        latest = snapshot
        held?.cancel()
        held = nil
        guard lyricsLoading else { return deliver(snapshot) }
        held = Task { [grace, weak self] in
            try? await Task.sleep(for: .seconds(grace))
            guard !Task.isCancelled else { return }
            self?.flush()
        }
    }

    /// Sends what is being held back, now.
    func flush() {
        guard held != nil, let latest else { return }
        held?.cancel()
        held = nil
        deliver(latest)
    }

    private func deliver(_ snapshot: LyricsSnapshot) {
        lastSent = Date()
        send(snapshot)
    }
}
