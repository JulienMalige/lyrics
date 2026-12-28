#if os(iOS)
import SwiftUI

// The Live Activity's two layouts, from their content alone: the widget
// extension puts them in the activity, the checks workflow draws them.

/// CarPlay Dashboard (240×78, 240×100 or 170×78 pt, says Apple) and the Watch's
/// Smart Stack: no room for meta chrome — the lyric IS the content. Two rows,
/// high contrast. No progress bar: an observer app can't seek, so it would
/// never be interactive and only steals space from the lyric.
struct ActivitySmallTile: View {
    let state: LyricsAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(state.currentLine)
                .font(.title3.bold())
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .contentTransition(.opacity)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(state.nextLine)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .id(state.nextLine)
                .transition(.push(from: .bottom))
        }
        .padding(10)
        .animation(.smooth(duration: 0.5), value: state)
    }
}

/// The Lock Screen: a small meta row, two text rows and the song's progress.
struct ActivityMediumTile: View {
    let state: LyricsAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: state.isPlaying ? "music.note" : "pause.fill")
                    .font(.caption2)
                Text(state.artist.isEmpty
                     ? state.title
                     : "\(state.title) — \(state.artist)")
                    .font(.caption)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if !state.sourceName.isEmpty {
                    Text(state.sourceName)
                        .font(.caption2.bold())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.white.opacity(0.15), in: Capsule())
                }
            }
            .foregroundStyle(.secondary)

            Text(state.currentLine)
                .font(.title2.bold())
                .lineLimit(2)
                .minimumScaleFactor(0.75)

            Text(state.nextLine)
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            ProgressView(value: state.progress)
                .tint(.white.opacity(0.85))
        }
        .padding(14)
    }
}
#endif
