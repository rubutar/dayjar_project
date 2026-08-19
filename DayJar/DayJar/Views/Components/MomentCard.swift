import SwiftUI

struct MomentCard: View {
    let moment: Moment
    let action: () -> Void
    @EnvironmentObject var store: MomentStore
    @Environment(\.colorScheme) private var scheme

    private let cardHeight: CGFloat = 76
    private let thumbSize: CGFloat = 56

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 12) {
                if !moment.photoNames.isEmpty {
                    thumbnail
                }
                if moment.voiceDuration != nil {
                    iconBadge(system: "waveform")
                }
                if moment.location != nil {
                    iconBadge(system: "mappin")
                }
                textBlock
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(height: cardHeight)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.surface2(scheme))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Theme.hairline(scheme), lineWidth: Space.hairline)
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var thumbnail: some View {
        ZStack(alignment: .bottomTrailing) {
            if let img = firstPhotoImage() {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: thumbSize, height: thumbSize)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Theme.surface1(scheme))
                    .frame(width: thumbSize, height: thumbSize)
                    .overlay(
                        Image(systemName: "photo")
                            .font(.system(size: 18))
                            .foregroundStyle(Theme.textMuted(scheme))
                    )
            }
            if moment.photoNames.count > 1 {
                Text("\(moment.photoNames.count)")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 5)
                    .frame(minWidth: 18, minHeight: 16)
                    .background(Theme.accent, in: Capsule())
                    .padding(3)
            }
        }
    }

    private func iconBadge(system: String) -> some View {
        Image(systemName: system)
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(Theme.accent)
            .frame(width: 28, height: 28)
            .background(Theme.accent.opacity(0.12), in: Circle())
    }

    private var textBlock: some View {
        VStack(alignment: .leading, spacing: 3) {
            if let t = moment.text, !t.isEmpty {
                Text(t)
                    .font(DJFont.body)
                    .foregroundStyle(Theme.textPrimary(scheme))
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .multilineTextAlignment(.leading)
            } else {
                Text(fallbackTitle)
                    .font(DJFont.body)
                    .foregroundStyle(Theme.textSecondary(scheme))
                    .lineLimit(1)
            }
            Text(moment.createdAt, style: .time)
                .font(DJFont.meta)
                .foregroundStyle(Theme.textMuted(scheme))
        }
    }

    private var fallbackTitle: String {
        if !moment.photoNames.isEmpty { return "Photo moment" }
        if moment.voiceDuration != nil { return "Voice note" }
        if moment.location != nil { return "Place pin" }
        return "Moment"
    }

    private func firstPhotoImage() -> UIImage? {
        guard let first = moment.photoNames.first,
              let uuid = UUID(uuidString: first) else { return nil }
        guard let photo = store.pendingPhotos.first(where: { $0.id == uuid }) else { return nil }
        return UIImage(data: photo.imageData)
    }
}
