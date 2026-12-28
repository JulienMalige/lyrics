#if os(iOS)
import AppIntents
import SwiftUI

/// The dashboard widget's content, for the small family: the line being sung
/// as large as it fits, the next one, and two buttons wide enough to hit
/// without aiming. Colours are the system's, because CarPlay and StandBy
/// remove the widget's background and draw it on their own.
struct LyricsTile: View {
    let moment: LyricsMoment

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !header.isEmpty {
                Text(header)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.bottom, 3)
            }
            Text(moment.current)
                .font(.system(size: 21, weight: .bold, design: .rounded))
                .lineLimit(3)
                .minimumScaleFactor(0.6)
                .contentTransition(.opacity)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            if !moment.next.isEmpty {
                Text(moment.next)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.top, 2)
            }
            HStack(spacing: 8) {
                if moment.isPlaying {
                    button("pause.fill", "Pause", PauseMusicIntent())
                } else {
                    button("play.fill", "Play", PlayMusicIntent())
                }
                button("forward.fill", "Next song", NextTrackIntent())
            }
            .padding(.top, 7)
        }
    }

    private var header: String {
        moment.artist.isEmpty ? moment.title : "\(moment.title) — \(moment.artist)"
    }

    private func button(_ symbol: String, _ label: String, _ intent: some AppIntent) -> some View {
        Button(intent: intent) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 36, maxHeight: 36)
                .background(Color.primary.opacity(0.14), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
#endif
