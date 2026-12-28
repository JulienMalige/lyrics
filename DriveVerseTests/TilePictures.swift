#if os(iOS)
import SwiftUI
import Testing
import UIKit
@testable import DriveVerse

/// Draws the widget and the Live Activity at the sizes Apple gives for CarPlay,
/// to be looked at (.github/workflows/checks.yml keeps them as an artifact):
/// there is no Mac to run a CarPlay simulator on. Does nothing elsewhere.
@MainActor
@Suite struct TilePictures {
    private static let songs: [(name: String, moment: LyricsMoment)] = [
        ("short", moment("Play it back", next: "Sing it like the night will never end")),
        ("usual", moment("Streetlights blur to ribbons on the glass", next: "Radio low, the city sliding past")),
        ("long", moment("And every single word I never said comes back to me when all the engines sleep",
                        next: "So roll the windows down and let the whole wide evening in")),
        ("paused", moment("Neon mile, carry me home", next: "Every word is one I've always known", isPlaying: false)),
        ("nolyrics", moment("No lyrics for this song", next: "")),
        ("waiting", .waiting(at: Date())),
    ]

    private static func moment(_ current: String, next: String, isPlaying: Bool = true) -> LyricsMoment {
        LyricsMoment(date: Date(), title: "Neon Mile", artist: "Demo Band",
                     current: current, next: next, isPlaying: isPlaying)
    }

    @Test func draw() throws {
        guard let path = ProcessInfo.processInfo.environment["PICTURES_DIR"] else { return }
        let folder = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        for (name, moment) in Self.songs {
            // CarPlay: the background is removed; its own is dark or light.
            for scheme in [ColorScheme.dark, .light] {
                let tile = LyricsTile(moment: moment)
                    .padding(16)
                    .frame(width: 170, height: 170)
                    .background(scheme == .dark ? Color.black : Color(white: 0.93))
                    .environment(\.colorScheme, scheme)
                try write(tile, size: CGSize(width: 170, height: 170),
                          to: folder.appendingPathComponent("widget-\(name)-\(scheme == .dark ? "dark" : "light").png"))
            }
            for size in [CGSize(width: 170, height: 78), CGSize(width: 240, height: 78), CGSize(width: 240, height: 100)] {
                let state = LyricsAttributes.ContentState(
                    title: moment.title, artist: moment.artist, sourceName: "Apple Music",
                    currentLine: moment.current, nextLine: moment.next, progress: 0.4, isPlaying: moment.isPlaying
                )
                let tile = ActivitySmallTile(state: state)
                    .frame(width: size.width, height: size.height)
                    .background(Color(white: 0.1))
                    .environment(\.colorScheme, .dark)
                try write(tile, size: size,
                          to: folder.appendingPathComponent("activity-\(name)-\(Int(size.width))x\(Int(size.height)).png"))
            }
        }
    }

    private func write(_ view: some View, size: CGSize, to file: URL) throws {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        renderer.proposedSize = ProposedViewSize(size)
        let image = try #require(renderer.uiImage)
        #expect(image.size == size, "\(file.lastPathComponent) overflows its tile: \(image.size)")
        try #require(image.pngData()).write(to: file)
    }
}
#endif
