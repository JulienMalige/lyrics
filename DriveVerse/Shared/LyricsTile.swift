import AppIntents
import SwiftUI

/// The dashboard widget's content, for the small family: the line being sung,
/// as large as it fits, and two buttons wide enough to hit without aiming.
/// Colours are the system's, because CarPlay and StandBy remove the widget's
/// background and draw it on their own.
struct LyricsTile: View {
    let moment: LyricsMoment

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !moment.header.isEmpty {
                Text(moment.header)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.bottom, 2)
            }
            FittedLyrics(
                current: moment.current, next: moment.next,
                sizes: [28, 25, 22, 19, 17, 15, 13], comfortable: 19,
                narrowest: 126 // the smaller iPhones' widget, less its margins
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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
