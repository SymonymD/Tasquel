import UIKit

// MARK: - App Icon

/// The home-screen icon, picked in Settings ▸ App Icon (the user, 2026-12-06, from the
/// concepts page: "use these for now and add to settings in the app under the appearance
/// section"). Match Theme, the default, is the retro icon while Retro is chosen and the
/// standard one otherwise; the others stay whatever the theme. Each is an Icon Composer file
/// in the Tasquel folder, named in ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES
/// (`AppIconChoiceTests.everyIconIsBuiltIntoTheApp`); its picture in Settings is a flat
/// drawing of it (`AppIconPicture…` in the asset catalog).
enum AppIconChoice: String, CaseIterable, Identifiable {
    /// In Settings' order: Match Theme, a line, then Tasquel and Light, its light version, then
    /// Retro, Notepad and Goal (the user, 2026-12-12; Light came last). Saved by raw value, so
    /// the order changes nothing saved.
    case matchTheme, tasquel, light, retro, notepad, goal

    /// UserDefaults key for the choice.
    static let key = "appIcon"
    /// The switch it replaced, Match App Icon to Theme (on by default): read while no
    /// choice has been saved, so someone who turned it off keeps Tasquel's icon.
    static let oldMatchesThemeKey = "matchAppIconToTheme"
    static let retroIconName = "AppIconRetro"

    var id: Self { self }

    var label: String {
        switch self {
        case .matchTheme: "Match Theme"
        case .tasquel: "Tasquel"
        case .retro: "Retro"
        case .notepad: "Notepad"
        case .goal: "Goal"
        case .light: "Light"
        }
    }

    /// The line under its name, where it needs one.
    var detail: String? {
        self == .matchTheme ? "Retro's icon with Retro, Tasquel's otherwise" : nil
    }

    /// Its picture in Settings.
    var pictureName: String {
        switch self {
        case .matchTheme: "AppIconPictureMatchTheme"
        case .tasquel: "AppIconPictureTasquel"
        case .retro: "AppIconPictureRetro"
        case .notepad: "AppIconPictureNotepad"
        case .goal: "AppIconPictureGoal"
        case .light: "AppIconPictureLight"
        }
    }

    /// The alternate icon iOS is asked for with this theme; nil is the app's own icon.
    func iconName(for mode: AppearanceMode) -> String? {
        switch self {
        case .matchTheme: mode == .retro ? Self.retroIconName : nil
        case .tasquel: nil
        case .retro: Self.retroIconName
        case .notepad: "AppIconNotepad"
        case .goal: "AppIconGoal"
        case .light: "AppIconLight"
        }
    }

    static func stored(in defaults: UserDefaults = .standard) -> AppIconChoice {
        if let raw = defaults.string(forKey: key) {
            return AppIconChoice(rawValue: raw) ?? .matchTheme
        }
        return defaults.object(forKey: oldMatchesThemeKey) as? Bool == false ? .tasquel : .matchTheme
    }

    func save(in defaults: UserDefaults = .standard) {
        defaults.set(rawValue, forKey: Self.key)
    }
}

/// Asks iOS for the icon the choice gives with the theme. iOS confirms each change with its
/// own short alert; that can't be hidden. Called only from Settings (a theme, an icon, or
/// Start Fresh).
enum AppIconSwitcher {
    static var isSupported: Bool { UIApplication.shared.supportsAlternateIcons }

    static func update(for mode: AppearanceMode, choice: AppIconChoice = .stored()) {
        let wanted = choice.iconName(for: mode)
        let app = UIApplication.shared
        guard app.supportsAlternateIcons, app.alternateIconName != wanted else { return }
        Task {
            do {
                try await app.setAlternateIconName(wanted)
            } catch {
                // iOS can refuse a change that comes too soon after another ("resource
                // temporarily unavailable"): try once more.
                try? await Task.sleep(for: .seconds(1))
                guard app.alternateIconName != wanted else { return }
                try? await app.setAlternateIconName(wanted)
            }
        }
    }
}
