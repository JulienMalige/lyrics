import CoreGraphics
import Testing
@testable import DriveVerse

@MainActor
@Suite struct FittedLyricsTests {
    private func order(_ current: String, next: String = "") -> [String] {
        FittedLyrics(current: current, next: next, sizes: [28, 22, 19, 15], comfortable: 19, narrowest: 126)
            .candidates.map { "\(Int($0.size))\($0.showsNext ? "+next" : "")" }
    }

    /// The order the sizes are tried in: the first that fits is shown.
    @Test func theNextLineGivesWayBeforeTheCurrentOneGetsSmall() {
        #expect(order("One more", next: "And again")
                == ["28+next", "22+next", "19+next", "28", "22", "19", "15+next", "15"])
        #expect(order("One more") == ["28", "22", "19", "15"])
    }

    /// SwiftUI cuts a word wider than its line in two: a size that leads there is not tried.
    @Test func aLongWordRulesOutTheSizesItDoesNotFit() {
        #expect(order("Straßenlaternen") == ["15"])
        #expect(order("Die Straßenlaternen, sie singen") == ["15"])
    }

    @Test func wordsAreFoundInEveryScript() {
        #expect(FittedLyrics.words(in: "Don't stop, sing it") == ["Don't", "stop", "sing", "it"])
        #expect(FittedLyrics.words(in: "夜の高速道路を走っていく").count > 2)
        #expect(FittedLyrics.words(in: "♪").isEmpty)
    }
}
