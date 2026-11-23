import SwiftUI

// MARK: - Group Slicer

/// The picker for groups shown one at a time: the week's drop-down (`WeekPanel`) and Last
/// Week (`LastWeekSheet`), whose every group at once was too much (the user, 2026-11-22 and
/// 2026-11-23). A segmented control, and in Retro outlined words (no gray system fills
/// there). Tall enough to hit easily: "the slicer contact areas are too thin" (2026-11-23).
struct GroupSlicer<Option: Hashable & Identifiable>: View {
    let options: [Option]
    @Binding var selection: Option
    let title: (Option) -> String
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
        } else {
            Picker("Show", selection: $selection) {
                ForEach(options) { Text(title($0)).tag($0) }
            }
            .pickerStyle(.segmented)
            .controlSize(.extraLarge)
            .accessibilityIdentifier(identifier)
        }
    }
}
