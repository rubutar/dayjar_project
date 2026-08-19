import SwiftUI

struct PeekView: View {
    let moment: Moment
    let isDim: Bool
    let side: Side
    let onTap: () -> Void
    var onExpand: (() -> Void)? = nil
    @EnvironmentObject var store: MomentStore
    @Environment(\.colorScheme) private var scheme

    enum Side { case leading, trailing }

    private let cardMaxWidth: CGFloat = 220
    private let thumbSize: CGFloat = 34
    private let iconSize: CGFloat = 26

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            if side == .trailing { leader }
            Group {
                if !isDim {
                    selectedCard
                } else {
                    Button(action: onTap) { card }
                        .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: cardMaxWidth, alignment: side == .leading ? .trailing : .leading)
            if side == .leading { leader }
        }
        .opacity(isDim ? 0.35 : 1)
    }

    private var selectedCard: some View {
        HStack(alignment: .top, spacing: 8) {
            if side == .trailing, let onExpand { expandButton(action: onExpand) }
            Button(action: onTap) {
                VStack(alignment: side == .leading ? .trailing : .leading, spacing: 4) {
                    Text(timeString)
                        .font(DJFont.meta)
                        .foregroundStyle(Theme.textMuted(scheme))
                    card
                        .padding(.horizontal, 0)
                        .padding(.vertical, 0)
                }
            }
            .buttonStyle(.plain)
            if side == .leading, let onExpand { expandButton(action: onExpand) }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .stroke(Theme.hairline(scheme), lineWidth: Space.hairline)
        )
    }

    private func expandButton(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: "arrow.up.left.and.arrow.down.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.textPrimary(scheme))
                .frame(width: 26, height: 26)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(Theme.hairline(scheme), lineWidth: Space.hairline))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open detail")
    }

    private var timeString: String {
        let f = DateFormatter()
        f.dateFormat = "MMM d · h:mm a"
        return f.string(from: moment.createdAt)
    }

    private var leader: some View {
        Rectangle()
            .fill(Theme.hairline(scheme))
            .frame(width: 14, height: Space.hairline)
            .padding(.top, 12)
    }

    private var card: some View {
        HStack(alignment: .center, spacing: 6) {
            if !moment.photoNames.isEmpty { photoThumb }
            if let dur = moment.voiceDuration { voiceChip(duration: dur) }
            if moment.location != nil { pinIcon }
            if let t = moment.text, !t.isEmpty {
                Text(t)
                    .font(DJFont.peek)
                    .foregroundStyle(Theme.textPrimary(scheme))
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .multilineTextAlignment(.leading)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var photoThumb: some View {
        ZStack(alignment: .bottomTrailing) {
            if let img = firstPhotoImage() {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: thumbSize, height: thumbSize)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Theme.surface1(scheme))
                    .frame(width: thumbSize, height: thumbSize)
                    .overlay(
                        Image(systemName: "photo")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.textMuted(scheme))
                    )
            }
            if moment.photoNames.count > 1 {
                Text("\(moment.photoNames.count)")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 4)
                    .frame(minWidth: 14, minHeight: 12)
                    .background(Theme.accent, in: Capsule())
                    .padding(2)
            }
        }
    }

    private func voiceChip(duration: TimeInterval) -> some View {
        HStack(spacing: 3) {
            Image(systemName: "waveform")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Theme.accent)
            Text("\(Int(duration))s")
                .font(DJFont.meta)
                .foregroundStyle(Theme.textSecondary(scheme))
        }
        .padding(.horizontal, 6)
        .frame(height: iconSize)
        .background(Theme.accent.opacity(0.12), in: Capsule())
    }

    private var pinIcon: some View {
        Image(systemName: "mappin")
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Theme.accent)
            .frame(width: iconSize, height: iconSize)
            .background(Theme.accent.opacity(0.12), in: Circle())
    }

    private func firstPhotoImage() -> UIImage? {
        guard let first = moment.photoNames.first,
              let uuid = UUID(uuidString: first) else { return nil }
        guard let photo = store.pendingPhotos.first(where: { $0.id == uuid }) else { return nil }
        return UIImage(data: photo.imageData)
    }
}
