import SwiftUI

struct ContentView: View {
    @EnvironmentObject var engine: SanitizerEngine

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "scissors")
                    .foregroundColor(.accentColor)
                Text("Paste Sanitizer")
                    .font(.headline)
            }

            Text("⌥⌘V — sanitize & paste")
                .font(.caption)
                .foregroundColor(.secondary)

            Divider()

            lastRunRow

            if !engine.accessibilityGranted {
                Divider()
                accessibilityRow
            }

            Divider()

            Button("Quit") { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
        .padding(12)
        .frame(width: 270)
    }

    @ViewBuilder
    private var lastRunRow: some View {
        if let result = engine.lastResult {
            if result.wasChanged {
                Label(
                    "Cleaned: \(result.changes.joined(separator: ", "))",
                    systemImage: "checkmark.circle.fill"
                )
                .font(.caption)
                .foregroundColor(.green)
            } else {
                Label("Last paste: nothing to clean", systemImage: "checkmark.circle")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        } else {
            Text("No pastes yet this session")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    private var accessibilityRow: some View {
        Button {
            let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
            NSWorkspace.shared.open(url)
        } label: {
            Label("Grant Accessibility access…", systemImage: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
                .font(.caption)
        }
        .buttonStyle(.plain)
    }
}
