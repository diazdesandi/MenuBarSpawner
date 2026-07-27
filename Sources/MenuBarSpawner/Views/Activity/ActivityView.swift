import SwiftUI

struct ActivityView: View {
    @Environment(SpawnerManager.self) private var manager

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Recent commands received over the control socket and GUI actions.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)

            Divider()

            if manager.activityLog.isEmpty {
                VStack {
                    Spacer()
                    Text("No activity yet.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(manager.activityLog) { entry in
                    HStack(spacing: 12) {
                        Text(entry.action)
                            .font(.callout.weight(.semibold))
                            .frame(width: 90, alignment: .leading)
                        Text(entry.detail)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Spacer()
                        Text(entry.date, style: .time)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 2)
                    .listRowBackground(Color.clear)
                }
                .listStyle(.inset)
                .scrollContentBackground(.hidden)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#if DEBUG
#Preview("Activity") {
    ActivityView()
        .environment(SpawnerManager.preview())
        .frame(width: 900, height: 640)
}

#Preview("Activity – empty") {
    ActivityView()
        .environment(SpawnerManager.preview(populated: false))
        .frame(width: 900, height: 640)
}
#endif
