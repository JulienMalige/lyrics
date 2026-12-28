import Foundation
import ImageIO
import SwiftUI
import Testing
import UniformTypeIdentifiers
@testable import DriveVerse

/// Draws the widget and the small Live Activity at the sizes Apple gives for
/// CarPlay, to be looked at: there is no Mac to run a CarPlay simulator on.
/// The checks workflow keeps them as artifacts, from macOS (with the core
/// tests, in a minute or two) and from an iOS simulator. Does nothing elsewhere.
@MainActor
@Suite struct TilePictures {
    private static let samples: [(name: String, moment: LyricsMoment)] = [
        ("1-intro", moment("♪ Neon Mile", next: "Streetlights blur to ribbons on the glass", header: "Demo Band")),
        ("2-short", moment("Play it back", next: "Sing it like the night will never end")),
        ("3-usual", moment("Streetlights blur to ribbons on the glass", next: "Radio low, the city sliding past")),
        ("4-long", moment("And every single word I never said comes back to me when all the engines sleep",
                          next: "So roll the windows down and let the whole wide evening in")),
        ("5-french", moment("On roule toutes vitres ouvertes jusqu'à la mer", next: "Et la nuit chante à tue-tête")),
        ("6-german", moment("Die Straßenlaternen singen leise mit", next: "Und keiner von uns will nach Haus")),
        ("7-japanese", moment("夜の高速道路を君と二人で走っていく", next: "窓を開けて歌おう")),
        ("8-nolyrics", moment("No lyrics for this song", next: "", header: "Neon Mile — Demo Band", isPlaying: false)),
        ("9-waiting", .waiting(at: Date())),
    ]

    private static func moment(_ current: String, next: String, header: String = "", isPlaying: Bool = true) -> LyricsMoment {
        LyricsMoment(date: Date(), header: header, current: current, next: next, isPlaying: isPlaying)
    }

    @Test func draw() throws {
        guard let path = ProcessInfo.processInfo.environment["PICTURES_DIR"] else { return }
        let folder = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        for (name, moment) in Self.samples {
            // The small widget is 170 pt on the larger iPhones and 158 on the others. CarPlay and StandBy
            // remove its background and draw it on their own, dark or light.
            for (width, scheme) in [(170.0, ColorScheme.dark), (170, .light), (158, .dark)] {
                let tile = LyricsTile(moment: moment)
                    .padding(16)
                    .frame(width: width, height: width)
                    .background(scheme == .dark ? Color.black : Color(white: 0.93))
                    .environment(\.colorScheme, scheme)
                try write(tile, size: CGSize(width: width, height: width),
                          to: folder.appendingPathComponent("widget-\(Int(width))-\(scheme == .dark ? "dark" : "light")-\(name).png"))
            }
            for (width, height) in [(170.0, 78.0), (240, 78), (240, 100)] {
                let tile = ActivitySmallTile(current: moment.current, next: moment.next)
                    .frame(width: width, height: height)
                    .background(Color(white: 0.1))
                    .environment(\.colorScheme, .dark)
                try write(tile, size: CGSize(width: width, height: height),
                          to: folder.appendingPathComponent("activity-\(Int(width))x\(Int(height))-\(name).png"))
            }
        }
    }

    private func write(_ view: some View, size: CGSize, to file: URL) throws {
        let scale = 3
        let renderer = ImageRenderer(content: view)
        renderer.scale = CGFloat(scale)
        renderer.proposedSize = ProposedViewSize(size)
        let image = try #require(renderer.cgImage)
        #expect(image.width == Int(size.width) * scale && image.height == Int(size.height) * scale,
                "\(file.lastPathComponent) overflows its tile: \(image.width)×\(image.height) pixels")
        let png = try #require(CGImageDestinationCreateWithURL(file as CFURL, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(png, image, nil)
        #expect(CGImageDestinationFinalize(png))
    }
}
