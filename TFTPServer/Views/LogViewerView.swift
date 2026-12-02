// TFTP Server — a native macOS GUI for the built-in TFTP service.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct LogViewerView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button {
                    copyLog()
                } label: {
                    Label("Copy", systemImage: "doc.on.doc")
                }
                Button {
                    exportLog()
                } label: {
                    Label("Export…", systemImage: "square.and.arrow.up")
                }
            }
            .disabled(appState.logEntries.isEmpty)
            .padding(.horizontal)
            .padding(.vertical, 6)

            Divider()

            List(appState.logEntries) { entry in
                HStack {
                    Text(entry.formattedDate)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.secondary)
                    Text(entry.source.rawValue)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.quaternary, in: Capsule())
                    Text(entry.message)
                }
            }
        }
    }

    private var logText: String {
        appState.logEntries.map(\.exportLine).joined(separator: "\n")
    }

    private func copyLog() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(logText, forType: .string)
    }

    private func exportLog() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "TFTPServer-log.txt"
        panel.allowedContentTypes = [.plainText]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try logText.write(to: url, atomically: true, encoding: .utf8)
        } catch {
            NSSound.beep()
        }
    }
}

#Preview {
    LogViewerView()
        .environmentObject(AppState())
}
