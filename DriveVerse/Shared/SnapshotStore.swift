import Foundation

/// The one file the app and its widget extension share, in their App Group.
struct SnapshotStore {
    static let appGroup = "group.com.julienmalige.lyrics"

    let directory: URL?

    init(directory: URL? = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SnapshotStore.appGroup)) {
        self.directory = directory
    }

    private var file: URL? { directory?.appendingPathComponent("now-playing.json") }

    @discardableResult
    func save(_ snapshot: LyricsSnapshot) -> Bool {
        guard let file, let data = try? JSONEncoder().encode(snapshot) else { return false }
#if os(iOS)
        // CarPlay is mostly used with the iPhone locked: the file must stay
        // readable then, which classes A and B do not allow.
        let options: Data.WritingOptions = [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
#else
        let options: Data.WritingOptions = [.atomic]
#endif
        return (try? data.write(to: file, options: options)) != nil
    }

    func load() -> LyricsSnapshot? {
        guard let file, let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(LyricsSnapshot.self, from: data)
    }
}
