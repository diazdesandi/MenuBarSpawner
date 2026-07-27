import SwiftUI

// MARK: - Item row
struct ItemRow: View {
    let item: SpawnedItem
    let onRemove: () -> Void

    private var kindLabel: String {
        if item.isSpacer { return "Spacer" }
        if item.imageData != nil { return "Image" }
        return "Symbol"
    }

    private var rowTitle: String {
        if !item.title.isEmpty { return item.title }
        if item.isSpacer { return "Spacer (\(Int(item.spacerWidth))pt)" }
        if item.imageData != nil { return "(image)" }
        return "(no label)"
    }

    var body: some View {
        HStack(spacing: 12) {
            iconBox

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(rowTitle)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(item.title.isEmpty ? .secondary : .primary)
                    Text(kindLabel)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                if let value = item.value, !value.isEmpty, value != item.title {
                    Text(value)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            if let color = item.tint.color {
                HStack(spacing: 6) {
                    Circle().fill(color).frame(width: 10, height: 10)
                    Text(item.tint.label).font(.callout).foregroundStyle(.secondary)
                }
            }

            Text(item.created, style: .relative)
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(width: 70, alignment: .trailing)

            Menu {
                Button("Remove", role: .destructive, action: onRemove)
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .frame(width: 22)
        }
        .padding(.vertical, 6)
    }

    private var iconBox: some View {
        Group {
            if item.isSpacer {
                Rectangle()
                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
                    .foregroundStyle(.secondary)
            } else if let data = item.imageData, let nsImage = NSImage(data: data) {
                Image(nsImage: nsImage).resizable().aspectRatio(contentMode: .fit).padding(6)
            } else if !item.icon.isEmpty,
                      NSImage(systemSymbolName: item.icon, accessibilityDescription: nil) != nil {
                Image(systemName: item.icon)
                    .font(.system(size: 16))
                    .foregroundStyle(item.tint.color ?? .primary)
            } else {
                Image(systemName: "square.dashed").foregroundStyle(.secondary)
            }
        }
        .frame(width: 36, height: 36)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
