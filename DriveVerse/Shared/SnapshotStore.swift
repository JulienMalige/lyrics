import Foundation

/// The one file the app and its widget extension share, in their App Group.
struct SnapshotStore {
    static let appGroup = "group.com.julienmalige.lyrics"

    let directory: URL?

    init(directory: URL? = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SnapshotStore.appGroup)) {
        self.directory = directory
    }

    private var file: URL? { directory?.appendingPathComponent("now-playing.json") }
    private var drawnFile: URL? { directory?.appendingPathComponent("widget-drawn.json") }

    @discardableResult
    func save(_ snapshot: LyricsSnapshot) -> Bool {
        write(snapshot, to: file)
    }

    func load() -> LyricsSnapshot? {
        read(LyricsSnapshot.self, from: file)
    }

    /// When the widget extension last built its timeline. iOS decides whether
    /// a reload the app asked for happens, and nothing else tells: Settings
    /// shows this beside the time the app last asked.
    func noteDrawn(at date: Date) {
        write([date], to: drawnFile)
    }

    func lastDrawn() -> Date? {
        read([Date].self, from: drawnFile)?.first
    }

    @discardableResult
    private func write(_ value: some Encodable, to file: URL?) -> Bool {
        guard let file, let data = try? JSONEncoder().encode(value) else { return false }
#if os(iOS)
        // CarPlay is mostly used with the iPhone locked: the file must stay
        // readable then, which classes A and B do not allow.
        let options: Data.WritingOptions = [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
#else
        let options: Data.WritingOptions = [.atomic]
#endif
        return (try? data.write(to: file, options: options)) != nil
    }

    private func read<Value: Decodable>(_ type: Value.Type, from file: URL?) -> Value? {
        guard let file, let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
