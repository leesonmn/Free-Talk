import AppKit
import SwiftUI

enum CommunityHelpEntrySource: String {
    case onboarding
    case settings
}

enum CommunityHelpLog {
    static func write(_ action: String, source: CommunityHelpEntrySource) {
        AppLogger.shared.write(
            "COMMUNITY_HELP action=\(action) source=\(source.rawValue)"
        )
    }
}

struct CommunityHelpSheet: View {
    let localization: LocalizationStore
    let source: CommunityHelpEntrySource
    var onClose: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(verbatim: localization.text("community.help.title"))
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: localization.text("community.help.intro"))
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            step("remote", systemImage: "appletvremote.gen4")
            step("local", systemImage: "waveform")
            step("ime", systemImage: "keyboard")
        }
        .padding(32)
        .frame(width: 516)
        .overlay(alignment: .topTrailing) { closeButton }
        .onAppear { CommunityHelpLog.write("presented", source: source) }
        .onDisappear { CommunityHelpLog.write("closed", source: source) }
    }

    private func step(_ name: String, systemImage: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(Color.accentColor)
                .frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: localization.text("community.help.\(name).title"))
                    .font(.system(size: 14, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: localization.text("community.help.\(name).detail"))
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var closeButton: some View {
        Button(action: close) {
            Image(systemName: "xmark")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 24, height: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.top, 7)
        .padding(.trailing, 7)
        .keyboardShortcut(.cancelAction)
        .accessibilityLabel(Text(localization.text("common.action.close")))
    }

    private func close() {
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }
}

struct CommunityHelpOverlay: View {
    let localization: LocalizationStore
    let source: CommunityHelpEntrySource
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.32)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture {
                    onClose()
                }

            CommunityHelpSheet(
                localization: localization,
                source: source,
                onClose: onClose
            )
            .background(
                Color(nsColor: .windowBackgroundColor),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 1)
            }
        }
        .onExitCommand {
            onClose()
        }
        .accessibilityElement(children: .contain)
    }
}
