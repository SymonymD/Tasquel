import Foundation

/// `-uiState <state>` (Debug builds only): the app opens with the new task field in a given
/// state, for screenshots while its look is worked out (JB, 2026-12-15: "I want to be able to
/// quickly iterate the UI, not wait 12 hours to see if a button looks right";
/// /Volumes/T7/Scratch/tools/uishot.sh). With `-demoData` (throwaway sample data, nothing
/// saved over real data) and `-demoFirstCard <name>`, that card opens alone at the top:
/// - `rest`: the card open, the field at rest
/// - `focused`: the field tapped, empty, with the keyboard
/// - `typing:<words>`: the words typed, the keyboard up (the bar, any Smart Add card)
/// - `optionsOpen:<words>`: the words typed and the options panel up in the keys' place
/// - `optionsClose:<words>`: as `optionsOpen`, then the panel put away again (for frames of its
///   way out with `-slowMotion`)
/// - `optionsToField:<words>`: as `optionsOpen`, then the field tapped while the panel is up
///   (the keyboard back in the panel's place)
/// - `optionsReminder:<words>`, `optionsTime:<words>`: as `optionsOpen`, with Reminder's or
///   Time's page open in the panel
/// - `editingTask`: the card's first plain checkbox task being renamed, with the keyboard
/// - `taskOptions`, `taskReminder`: that task's type and mode popup open, or its Reminder page
/// - `taskOptions:<words>`: the words added by Return, then the new task's popup open (a task
///   with a date, a repeat and a time: "Pay rent every other Friday 10am")
/// - `barLight:<words>|<more>`: the words typed, 1.5 s on the more added (the bar's Smart Add
///   lights and grows), and once it has, back to the words (it shrinks): for frames with
///   `-slowMotion` (JB, 2026-12-15 8:50 PM)
/// In a Release build `state` is always nil.
enum DebugUIState {
    enum State: Equatable {
        case rest, focused, editingTask, taskOptions, taskReminder
        case taskOptionsFor(String)
        case typing(String)
        case optionsReminder(String)
        case optionsTime(String)
        case optionsOpen(String)
        case optionsClose(String)
        case optionsToField(String)
        /// The words typed, then more that light the bar's Smart Add, then back.
        case barLight(String, String)
    }

    static let state: State? = {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-uiState"), arguments.indices.contains(index + 1) else { return nil }
        let value = arguments[index + 1]
        let (kind, words) = value.split(separator: ":", maxSplits: 1).map(String.init).splitPair
        switch kind {
        case "rest": return .rest
        case "focused": return .focused
        case "editingTask": return .editingTask
        case "taskOptions": return words.map { .taskOptionsFor($0) } ?? .taskOptions
        case "taskReminder": return .taskReminder
        case "optionsReminder": return .optionsReminder(words ?? "")
        case "optionsTime": return .optionsTime(words ?? "")
        case "typing", "typingPlain": return .typing(words ?? "")
        case "optionsOpen": return .optionsOpen(words ?? "")
        case "optionsClose": return .optionsClose(words ?? "")
        case "optionsToField": return .optionsToField(words ?? "")
        case "barLight":
            let parts = (words ?? "").split(separator: "|", maxSplits: 1).map(String.init)
            return .barLight(parts.first ?? "", parts.count > 1 ? parts[1] : "")
        default: return nil
        }
        #else
        return nil
        #endif
    }()

    /// The card it opens: `-demoFirstCard`'s, else Errands.
    static let cardName: String = {
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-demoFirstCard"), arguments.indices.contains(index + 1) {
            return arguments[index + 1]
        }
        return "Errands"
    }()

    /// Set up once a launch (the neighbor weeks' pages build the same card again).
    static var didApply = false
    /// `taskOptions:<words>`: the task added, its row to open its popup as it appears.
    static var opensAddedTask = false

    /// The options' page the state opens: "reminder" or "time" (in the panel or a task's popup).
    static var optionsPage: String? {
        switch state {
        case .optionsReminder, .taskReminder: "reminder"
        case .optionsTime: "time"
        default: nil
        }
    }
    static var didOpenPage = false

    /// `-slowMotion <n>` (Debug only): the bar's and panel's moves (`KeyboardMotion`) take n
    /// times as long, so screenshots catch them partway (JB, 2026-12-15: the options' contents
    /// showed before their panel came up). 1 otherwise.
    static let motionScale: Double = {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-slowMotion"), arguments.indices.contains(index + 1),
           let scale = Double(arguments[index + 1]), scale > 0 {
            return scale
        }
        #endif
        return 1
    }()
}

private extension Array where Element == String {
    var splitPair: (String, String?) { (first ?? "", count > 1 ? self[1] : nil) }
}
