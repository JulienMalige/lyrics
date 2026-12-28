import SwiftUI
#if canImport(UIKit)
import UIKit
private typealias PlatformFont = UIFont
#else
import AppKit
private typealias PlatformFont = NSFont
#endif

/// The line being sung, as large as all of it fits, and the next one under it.
/// On a car's screen the first matters most, so the next line gives way before
/// the current one gets small, and no size is used that would cut a word in
/// two (SwiftUI does that to a word wider than its line).
struct FittedLyrics: View {
    let current: String
    let next: String
    /// Point sizes to try, largest first.
    let sizes: [CGFloat]
    /// Down to this size the next line stays; below it, only where there is room left.
    let comfortable: CGFloat
    /// The narrowest a line gets, in points: what the widest word must fit.
    let narrowest: CGFloat

    struct Candidate: Hashable {
        let size: CGFloat
        let showsNext: Bool
    }

    var body: some View {
        ViewThatFits(in: .vertical) {
            ForEach(candidates, id: \.self) { candidate in
                VStack(alignment: .leading, spacing: 3) {
                    line(candidate.size)
                        .fixedSize(horizontal: false, vertical: true)
                    if candidate.showsNext {
                        Text(next)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }
            // Longer than all of them: as many words as there is room for.
            line(sizes.last ?? 13)
        }
    }

    /// In order of preference; the first one that fits is shown.
    var candidates: [Candidate] {
        let widest = Self.words(in: current).map(Self.width(of:)).max() ?? 0
        let usable = sizes.filter { widest * $0 / Self.reference <= narrowest }
        guard !next.isEmpty else { return usable.map { Candidate(size: $0, showsNext: false) } }
        let large = usable.filter { $0 >= comfortable }
        let small = usable.filter { $0 < comfortable }
        return large.map { Candidate(size: $0, showsNext: true) }
            + large.map { Candidate(size: $0, showsNext: false) }
            + small.flatMap { [Candidate(size: $0, showsNext: true), Candidate(size: $0, showsNext: false)] }
    }

    private func line(_ size: CGFloat) -> some View {
        Text(current)
            .font(.system(size: size, weight: .bold))
            .contentTransition(.opacity)
    }

    /// What a line break cannot fall into, in any script (Japanese and Thai
    /// have words and no spaces).
    nonisolated static func words(in line: String) -> [String] {
        var words: [String] = []
        line.enumerateSubstrings(in: line.startIndex..., options: .byWords) { word, _, _, _ in
            if let word { words.append(word) }
        }
        return words
    }

    private nonisolated static let reference: CGFloat = 20

    /// At the reference size, with a comma: punctuation stays on its word's line.
    private nonisolated static func width(of word: String) -> CGFloat {
        let font = PlatformFont.systemFont(ofSize: reference, weight: .bold)
        return ("\(word)," as NSString).size(withAttributes: [.font: font]).width
    }
}
