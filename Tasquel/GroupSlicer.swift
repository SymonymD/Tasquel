import SwiftUI

// MARK: - Group Slicer

/// The picker for groups shown one at a time: the week's drop-down (`WeekPanel`) and Last
/// Week (`LastWeekSheet`), whose every group at once was too much (the user, 2026-11-22 and
/// 2026-11-23). A segmented control, and in Retro outlined words (no gray system fills
/// there). Tall enough to hit easily: "the slicer contact areas are too thin" (2026-11-23).
/// Where the names don't all fit, the short ones (`shortTitle`: "Once", "Carry"): five names
/// side by side were cut on every iPhone, "One-Ti…" and "Carry O…" (the 2026-11-26 review).
/// VoiceOver always hears the full name.
struct GroupSlicer<Option: Hashable & Identifiable>: View {
    let options: [Option]
    @Binding var selection: Option
    let title: (Option) -> String
    var shortTitle: ((Option) -> String)? = nil
    let retroTitle: (Option) -> String
    let theme: AppearanceMode
    let rc: RetroColor
    var identifier = ""

    /// The height of each segment, at least a finger's.
    @ScaledMetric(relativeTo: .subheadline) private var height: CGFloat = 44

    var body: some View {
        if Theme.isRetro(theme) {
            HStack(spacing: 2) {
                ForEach(options) { option in
                    let isChosen = option == selection
                    Button { selection = option } label: {
                        Text(retroTitle(option))
                            .font(.system(.subheadline, design: .monospaced).bold())
                            .foregroundStyle(isChosen ? Theme.accent(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .padding(.horizontal, 6)
                            .frame(maxWidth: .infinity, minHeight: height)
                            .overlay {
                                if isChosen { RoundedRectangle(cornerRadius: 2).stroke(Theme.accent(theme, rc: rc), lineWidth: 1.5) }
                            }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(title(option))
                    .accessibilityAddTraits(isChosen ? .isSelected : [])
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(identifier)
        } else if let shortTitle {
            ViewThatFits(in: .horizontal) {
                picker(title)
                picker(shortTitle)
            }
        } else {
            picker(title)
        }
    }

    private func picker(_ name: @escaping (Option) -> String) -> some View {
        Picker("Show", selection: $selection) {
            ForEach(options) { Text(name($0)).accessibilityLabel(title($0)).tag($0) }
        }
        .pickerStyle(.segmented)
        .controlSize(.extraLarge)
        .accessibilityIdentifier(identifier)
    }
}
