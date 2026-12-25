import SwiftUI

enum FontLibraryFilter: Hashable {
    case all
    case favorites
    case recent
    case category(String)
    case group(String)
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal: proposal, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, origin) in result.origins.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
                proposal: .unspecified
            )
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (origins: [CGPoint], size: CGSize) {
        let maxWidth = proposal.width ?? .infinity
        var origins: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var width: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            width = max(width, x - spacing)
        }

        return (origins, CGSize(width: width, height: y + rowHeight))
    }
}

struct FilterBubble: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(selected ? Color.accentColor : Color.secondary.opacity(0.12), in: Capsule())
                .foregroundStyle(selected ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct FontBubble: View {
    let font: FontRecord
    let selected: Bool
    let favorite: Bool
    var onSelect: () -> Void
    var onFavorite: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Text(font.family)
                    .font(.custom(font.family, size: 18))
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: onFavorite) {
                    Image(systemName: favorite ? "star.fill" : "star")
                        .foregroundStyle(favorite ? Color.accentColor : Color.secondary)
                        .padding(4)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(favorite ? "Remove \(font.family) from favorites" : "Add \(font.family) to favorites")
            }
            Text("The quick brown fox")
                .font(.custom(font.family, size: 15))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .lineSpacing(4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(selected ? Color.accentColor.opacity(0.16) : Color.secondary.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(selected ? Color.accentColor : Color.clear, lineWidth: 2)
        )
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .onTapGesture(perform: onSelect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityLabel("\(font.family)\(favorite ? ", favorite" : "")")
    }
}

struct FontChoiceRow: View {
    let font: FontRecord
    let selected: Bool
    let favorite: Bool
    var showsFavorite: Bool = true
    var onSelect: () -> Void
    var onFavorite: () -> Void = {}

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onSelect) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(font.family)
                        .font(.custom(font.family, size: 17))
                        .lineSpacing(3)
                    Text("The quick brown fox")
                        .font(.custom(font.family, size: 14))
                        .foregroundStyle(selected ? Color.white.opacity(0.86) : Color.secondary)
                        .lineSpacing(3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            if showsFavorite {
                Button(action: onFavorite) {
                    Image(systemName: favorite ? "star.fill" : "star")
                        .foregroundStyle(selected ? Color.white : (favorite ? Color.accentColor : Color.secondary))
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(favorite ? "Remove \(font.family) from favorites" : "Add \(font.family) to favorites")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(selected ? Color.accentColor : Color.secondary.opacity(0.08))
        )
        .foregroundStyle(selected ? Color.white : Color.primary)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
