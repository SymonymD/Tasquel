import Testing
import UIKit
@testable import Tasquel

/// Settings ▸ App Icon (the user, 2026-12-06: "use these for now and add to settings in the
/// app under the appearance section"): Match Theme, Tasquel, Retro, Notepad, Goal, Light.
@MainActor
struct AppIconChoiceTests {
    private func throwawayDefaults() -> UserDefaults {
        let name = "AppIconChoiceTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func choicesAreInThePickersOrder() {
        #expect(AppIconChoice.allCases.map(\.label) == ["Match Theme", "Tasquel", "Light", "Retro", "Notepad", "Goal"])
    }

    @Test func matchThemeIsRetrosIconWithRetroAndTasquelsOtherwise() {
        for mode in AppearanceMode.allCases {
            #expect(AppIconChoice.matchTheme.iconName(for: mode) == (mode == .retro ? "AppIconRetro" : nil), "\(mode)")
        }
    }

    @Test func aPickedIconStaysWhateverTheTheme() {
        for mode in AppearanceMode.allCases {
            #expect(AppIconChoice.tasquel.iconName(for: mode) == nil)
            #expect(AppIconChoice.retro.iconName(for: mode) == "AppIconRetro")
            #expect(AppIconChoice.notepad.iconName(for: mode) == "AppIconNotepad")
            #expect(AppIconChoice.goal.iconName(for: mode) == "AppIconGoal")
            #expect(AppIconChoice.light.iconName(for: mode) == "AppIconLight")
        }
    }

    /// Before the picker, a switch (Match App Icon to Theme, on by default): someone who
    /// turned it off kept Tasquel's icon with Retro, and still does.
    @Test func noChoiceYetFollowsTheOldSwitch() {
        let defaults = throwawayDefaults()
        #expect(AppIconChoice.stored(in: defaults) == .matchTheme)
        defaults.set(false, forKey: "matchAppIconToTheme")
        #expect(AppIconChoice.stored(in: defaults) == .tasquel)
        defaults.set(true, forKey: "matchAppIconToTheme")
        #expect(AppIconChoice.stored(in: defaults) == .matchTheme)
    }

    @Test func aSavedChoiceIsReadBack() {
        let defaults = throwawayDefaults()
        defaults.set(false, forKey: "matchAppIconToTheme")
        AppIconChoice.goal.save(in: defaults)
        #expect(AppIconChoice.stored(in: defaults) == .goal)
        AppIconChoice.matchTheme.save(in: defaults)
        #expect(AppIconChoice.stored(in: defaults) == .matchTheme)
    }

    /// One a later version adds, read by this one: the default, as an unknown theme reads as System.
    @Test func anUnknownChoiceReadsAsMatchTheme() {
        let defaults = throwawayDefaults()
        defaults.set("sparkles", forKey: AppIconChoice.key)
        #expect(AppIconChoice.stored(in: defaults) == .matchTheme)
    }

    /// Each icon a choice asks iOS for is built into the app (an Icon Composer file named in
    /// ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES), or iOS refuses the change.
    @Test func everyIconIsBuiltIntoTheApp() throws {
        let icons = try #require(Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any])
        let alternates = try #require(icons["CFBundleAlternateIcons"] as? [String: Any])
        for choice in AppIconChoice.allCases {
            for mode in AppearanceMode.allCases {
                if let name = choice.iconName(for: mode) {
                    #expect(alternates[name] != nil, "\(name) is built into the app")
                }
            }
        }
    }

    @Test func everyChoiceHasItsPicture() {
        for choice in AppIconChoice.allCases {
            #expect(UIImage(named: choice.pictureName) != nil, "\(choice)")
        }
    }
}
