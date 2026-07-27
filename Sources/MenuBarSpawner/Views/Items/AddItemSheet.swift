import SwiftUI
import UniformTypeIdentifiers

private let presetIcons: [(label: String, symbol: String)] = [
    ("Circle",  "circle.fill"),    ("Star",    "star.fill"),
    ("Bell",    "bell.fill"),      ("Bolt",    "bolt.fill"),
    ("Flag",    "flag.fill"),      ("Heart",   "heart.fill"),
    ("Cloud",   "cloud.fill"),     ("Flame",   "flame.fill"),
    ("Gear",    "gearshape.fill"), ("Tag",     "tag.fill"),
    ("Lock",    "lock.fill"),      ("Key",     "key.fill"),
    ("Eye",     "eye.fill"),       ("Wifi",    "wifi"),
    ("Battery", "battery.100"),   ("Chart",   "chart.bar.fill"),
]

// MARK: - Add Item sheet
struct AddItemSheet: View {
    @Environment(SpawnerManager.self) private var manager
    @Binding var isPresented: Bool

    @State private var newTitle     = ""
    @State private var newValue     = ""
    @State private var selectedIcon = "circle.fill"
    @State private var customIcon   = ""
    @State private var useCustom    = false
    @State private var selectedTint = ItemTint.neutral

    @State private var kind             = ItemKindOption.symbol
    @State private var pickedImageData: Data?
    @State private var imageIsTemplate  = false
    @State private var spacerWidth: Double = 20

    private var resolvedIcon: String { useCustom ? customIcon : selectedIcon }

    private var canSpawn: Bool {
        switch kind {
        case .symbol: !resolvedIcon.isEmpty || !newTitle.isEmpty
        case .image:  pickedImageData != nil
        case .spacer: true
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("New Item")
                .font(.title3.weight(.semibold))

            Picker("Kind", selection: $kind) {
                ForEach(ItemKindOption.allCases, id: \.self) { option in
                    Label(option.label, systemImage: option.systemImage).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            if kind != .spacer {
                LabeledContent("Label") {
                    TextField("optional text", text: $newTitle).textFieldStyle(.roundedBorder)
                }
                LabeledContent("Value") {
                    TextField("copied on click (defaults to label)", text: $newValue)
                        .textFieldStyle(.roundedBorder)
                }
            }

            switch kind {
            case .symbol:
                symbolControls
            case .image:
                imageControls
            case .spacer:
                spacerControls
            }

            if kind != .spacer {
                Text("Tint").foregroundStyle(.secondary)
                tintPicker
            }

            Spacer(minLength: 0)

            HStack {
                preview
                Spacer()
                Button("Cancel") { isPresented = false }
                Button {
                    spawn()
                    isPresented = false
                } label: {
                    Label("Spawn", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canSpawn)
            }
        }
        .padding(24)
        .frame(width: 460, height: 480)
    }

    private var symbolControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Icon").foregroundStyle(.secondary)

            LazyVGrid(columns: Array(repeating: GridItem(.fixed(30), spacing: 6), count: 12), spacing: 6) {
                ForEach(presetIcons, id: \.symbol) { item in
                    Button {
                        selectedIcon = item.symbol
                        useCustom    = false
                        customIcon   = ""
                    } label: {
                        Image(systemName: item.symbol)
                            .font(.system(size: 13))
                            .frame(width: 26, height: 26)
                            .background(
                                selectedIcon == item.symbol && !useCustom
                                    ? Color.accentColor.opacity(0.2) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 5, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                    .help(item.label)
                }
            }

            HStack {
                Toggle("Custom SF Symbol", isOn: $useCustom)
                    .toggleStyle(.checkbox)
                if useCustom {
                    TextField("e.g. airpodspro", text: $customIcon)
                        .textFieldStyle(.roundedBorder)
                }
            }
        }
    }

    private var imageControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Button {
                    presentImagePicker()
                } label: {
                    Label(pickedImageData == nil ? "Choose Image…" : "Change Image…", systemImage: "photo")
                }
                .buttonStyle(.bordered)

                if let data = pickedImageData, let nsImage = NSImage(data: data) {
                    Image(nsImage: nsImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 22, height: 22)
                        .background(.quaternary, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                }
            }
            Toggle("Render as template (monochrome)", isOn: $imageIsTemplate)
                .toggleStyle(.checkbox)
        }
    }

    // A standalone panel (rather than SwiftUI's .fileImporter, which is sheet-attached)
    // so it isn't tied to — and can't be dismissed by resigning key on — this sheet's window.
    private func presentImagePicker() {
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.level = .modalPanel
        panel.begin { response in
            guard response == .OK, let url = panel.url, let data = try? Data(contentsOf: url) else { return }
            pickedImageData = data
        }
    }

    private var spacerControls: some View {
        HStack {
            Text("Width").foregroundStyle(.secondary).frame(width: 42, alignment: .leading)
            Slider(value: $spacerWidth, in: 4...80, step: 1)
            Text("\(Int(spacerWidth))pt")
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .trailing)
        }
    }

    private func spawn() {
        switch kind {
        case .symbol:
            manager.spawn(
                title: newTitle,
                icon: resolvedIcon,
                tint: selectedTint,
                value: newValue.isEmpty ? nil : newValue
            )
        case .image:
            guard let pickedImageData else { return }
            manager.spawn(
                title: newTitle,
                imageData: pickedImageData,
                imageIsTemplate: imageIsTemplate,
                tint: selectedTint,
                value: newValue.isEmpty ? nil : newValue
            )
        case .spacer:
            manager.spawn(title: "", isSpacer: true, spacerWidth: spacerWidth)
        }
    }

    private var tintPicker: some View {
        HStack(spacing: 8) {
            ForEach(ItemTint.allCases, id: \.self) { tint in
                Button {
                    selectedTint = tint
                } label: {
                    Circle()
                        .fill(tint.color ?? Color.secondary.opacity(0.35))
                        .frame(width: 20, height: 20)
                        .overlay {
                            if selectedTint == tint {
                                Circle().strokeBorder(.primary, lineWidth: 2)
                            }
                        }
                }
                .buttonStyle(.plain)
                .help(tint.label)
            }
        }
    }

    private var preview: some View {
        HStack(spacing: 4) {
            switch kind {
            case .symbol:
                if !resolvedIcon.isEmpty,
                   NSImage(systemSymbolName: resolvedIcon, accessibilityDescription: nil) != nil {
                    Image(systemName: resolvedIcon)
                        .foregroundStyle(selectedTint.color ?? .primary)
                }
                if !newTitle.isEmpty { Text(newTitle) }
            case .image:
                if let data = pickedImageData, let nsImage = NSImage(data: data) {
                    Image(nsImage: nsImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 16, height: 16)
                } else {
                    Image(systemName: "photo").foregroundStyle(.secondary)
                }
                if !newTitle.isEmpty { Text(newTitle) }
            case .spacer:
                Rectangle()
                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
                    .foregroundStyle(.secondary)
                    .frame(width: max(8, spacerWidth * 0.4), height: 14)
                Text("\(Int(spacerWidth))pt").foregroundStyle(.secondary)
            }
        }
        .font(.caption)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}
