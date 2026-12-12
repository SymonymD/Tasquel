import SwiftUI
import UIKit

/// A task's or item's link button (`TaskLink`), its icon the link's kind (`LinkKind.symbol`):
/// opens the link, in its app where iOS has one
/// (Spotify), else the browser. Held, a menu: Copy Link, and where it can be changed (not a
/// past week) Edit Link (the rename, on the link's line) and Remove Link (the user,
/// 2026-11-19: the link was only in the type and mode popup, where they didn't look). The
/// one long-press menu in a card's rows: the rows have no other hold, and an open card isn't
/// moved by one.
struct LinkOpenButton<Label: View>: View {
    let link: URL
    /// The task's or item's name, for UI tests: `Open link <name>`.
    let name: String
    let canEdit: Bool
    let onEdit: () -> Void
    let onRemove: () -> Void
    @ViewBuilder let label: () -> Label
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button(action: { openURL(link) }, label: label)
            .buttonStyle(.plain)
            .contextMenu {
                Button("Copy Link", systemImage: "doc.on.doc") { UIPasteboard.general.url = link }
                if canEdit {
                    Button("Edit Link", systemImage: "pencil", action: onEdit)
                    Button("Remove Link", systemImage: "trash", role: .destructive, action: onRemove)
                }
            }
            .accessibilityLabel("Open \(TaskLink.kind(link).noun), \(TaskLink.siteName(link))")
            .accessibilityIdentifier("Open link \(name)")
            .accessibilityAction(named: "Copy Link") { UIPasteboard.general.url = link }
            .accessibilityActions {
                if canEdit {
                    Button("Edit Link", action: onEdit)
                    Button("Remove Link", action: onRemove)
                }
            }
    }
}

/// A link's line under a rename field (a task's or an item's), the card's width: its address
/// without "https://" (`TaskLink.shown`), to edit or paste over, and ✕ to take it away
/// (`address` nil: no line). Return there saves name and link, as Done does.
struct LinkLineField: View {
    @Binding var address: String?
    var isFocused: FocusState<Bool>.Binding
    /// The name's field, which gets the keyboard when the ✕ takes the line it was on.
    var nameFocused: FocusState<Bool>.Binding
    let theme: AppearanceMode
    let rc: RetroColor
    var size: CGFloat = 14
    /// What the empty line says: "Link", or for a cancel link being added, where to paste it.
    var placeholder = "Link"
    let onSubmit: () -> Void
    let onFocusChange: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "link")
                .font(.expandedCard(size: size - 1))
                .foregroundStyle(Theme.link(theme))
                .hiddenFromVoiceOver()
            TextField(placeholder, text: Binding(get: { address ?? "" }, set: { address = $0 }))
                .font(Theme.isRetro(theme) ? .expandedCard(size: size, design: .monospaced) : .expandedCard(size: size))
                .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                .keyboardType(.URL)
                .textContentType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused(isFocused)
                .onSubmit(onSubmit)
                .onChange(of: isFocused.wrappedValue) { _, _ in onFocusChange() }
                .accessibilityLabel("Link")
                .accessibilityIdentifier("Task link")
            Button {
                TextInputHit.keepTyping()  // the rename goes on
                let hadKeyboard = isFocused.wrappedValue
                address = nil
                if hadKeyboard { nameFocused.wrappedValue = true }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.expandedCard(size: size + 1))
                    .foregroundStyle(Theme.textTertiary(theme, rc: rc))
                    .touchTarget()
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove link")
        }
        // The card's width: an address is long.
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardField(theme, rc: rc, outset: true)
    }
}

/// A link button's face: its kind's icon (`LinkKind.symbol`) in an unfilled ring, both the
/// link purple (`Theme.link`), so it looks like a button that opens something (the user,
/// 2026-11-20). `diameter` is the ring's at the default text size; it grows with the text,
/// as the row's other controls do (`expandedCardControl`).
struct LinkBadge: View {
    let link: URL
    let theme: AppearanceMode
    let diameter: CGFloat

    var body: some View {
        let size = expandedCardControl(diameter)
        Image(systemName: TaskLink.kind(link).symbol)
            .font(.system(size: size * 0.5, weight: .medium))
            .foregroundStyle(Theme.link(theme))
            .frame(width: size, height: size)
            .overlay { Circle().strokeBorder(Theme.link(theme), lineWidth: max(1.5, size / 20)) }
    }
}

extension LinkKind {
    /// Its icon: what the link is, not whose (the user, 2026-11-19, brainstorming a Spotify
    /// logo or a note; no brand logos: their owners' rules, and App Review 5.2). A song a
    /// note, a podcast a microphone, a video a play button…
    var symbol: String {
        switch self {
        case .song: "music.note"
        case .album, .playlist: "music.note.list"
        case .artist: "music.mic"
        case .podcast, .episode: "mic"
        case .audiobook: "book"
        case .video: "play.rectangle"
        case .show: "tv"
        case .place: "mappin.and.ellipse"
        case .shopping: "bag"
        case .article: "newspaper"
        case .document: "doc.text"
        case .meeting: "video"
        case .subscription: "creditcard"
        case .link: "link"
        }
    }
}
