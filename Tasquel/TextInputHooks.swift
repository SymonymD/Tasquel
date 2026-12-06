import UIKit

// MARK: - Swapping a UIKit method

/// Swaps `original` on `type` for `replacement` (both on `type`), so calling `replacement`
/// afterwards calls the original. If `type` only inherits `original`, it's given its own
/// copy first, so the class it inherits from (every responder, for `keyCommands`) is left
/// alone. Used for the two text-field behaviors below that SwiftUI has no setting for.
enum MethodSwap {
    static func exchange(_ type: AnyClass, _ original: Selector, _ replacement: Selector) {
        guard let originalMethod = class_getInstanceMethod(type, original),
              let replacementMethod = class_getInstanceMethod(type, replacement) else { return }
        if class_addMethod(type, original, method_getImplementation(replacementMethod), method_getTypeEncoding(replacementMethod)) {
            class_replaceMethod(type, replacement, method_getImplementation(originalMethod), method_getTypeEncoding(originalMethod))
        } else {
            method_exchangeImplementations(originalMethod, replacementMethod)
        }
    }
}

// MARK: - Escape

/// Escape on a hardware keyboard, in any text field: posted as `pressed`, so the rename
/// field that has the keyboard can put the old name back. SwiftUI's key handlers
/// (`onKeyPress`, a cancel-shortcut button) never heard it in a wrapping field, a text
/// view underneath; a key command on the field itself, put ahead of the system's handling,
/// does. `install` adds it once at launch. Apple-only, like any UIKit behavior.
/// The text field or view being typed in, and whether a point in the key window (SwiftUI's
/// global space) is on one: for ContentView's tap that ends typing.
enum TextInputHit {
    /// Called by a button that belongs to the field being typed in (Smart Add, the add row's
    /// options, an add note's Undo, a link line's ✕), or that opens a field, so the tap that
    /// pressed it doesn't also end the typing (ContentView's `endTyping`, just after). For
    /// half a second: pressed by VoiceOver or a hardware keyboard, no tap follows to use it
    /// up, and a later tap outside must still end the typing.
    static func keepTyping() {
        keepsTypingUntil = CACurrentMediaTime() + 0.5
    }

    static var keepsTyping: Bool { CACurrentMediaTime() < keepsTypingUntil }

    private static var keepsTypingUntil: CFTimeInterval = 0

    static func typingField() -> UIView? {
        keyWindow.flatMap(typingField(in:))
    }

    /// On a text field, or on the fill drawn around one (`cardField`: up to 8 points beside
    /// its text and 5 above and below), which reads as the field.
    static func isTextField(at point: CGPoint, near field: UIView?) -> Bool {
        if let field, field.convert(field.bounds, to: nil).insetBy(dx: -10, dy: -8).contains(point) { return true }
        var view = keyWindow?.hitTest(point, with: nil)
        while let current = view {
            if isTextInput(current) { return true }
            view = current.superview
        }
        return false
    }

    private static var keyWindow: UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }
    }

    private static func isTextInput(_ view: UIView) -> Bool {
        view is UITextField || view is UITextView
    }

    private static func typingField(in view: UIView) -> UIView? {
        if isTextInput(view), view.isFirstResponder { return view }
        for subview in view.subviews {
            if let field = typingField(in: subview) { return field }
        }
        return nil
    }
}

enum EscapeKey {
    static let pressed = Notification.Name("TasquelEscapeKeyPressed")
    private static var isInstalled = false

    static func install() {
        guard !isInstalled else { return }
        isInstalled = true
        MethodSwap.exchange(UITextView.self, #selector(getter: UIResponder.keyCommands), #selector(UITextView.escapeKeyCommands))
        MethodSwap.exchange(UITextField.self, #selector(getter: UIResponder.keyCommands), #selector(UITextField.escapeKeyCommands))
    }

    static func command(action: Selector) -> UIKeyCommand {
        let command = UIKeyCommand(input: UIKeyCommand.inputEscape, modifierFlags: [], action: action)
        command.wantsPriorityOverSystemBehavior = true
        return command
    }
}

extension UITextView {
    /// After `EscapeKey.install`, this is `keyCommands`: UIKit's, plus Escape.
    @objc fileprivate func escapeKeyCommands() -> [UIKeyCommand]? {
        (escapeKeyCommands() ?? []) + [EscapeKey.command(action: #selector(escapePressed))]
    }

    @objc func escapePressed() {
        NotificationCenter.default.post(name: EscapeKey.pressed, object: self)
    }
}

extension UITextField {
    /// After `EscapeKey.install`, this is `keyCommands`: UIKit's, plus Escape.
    @objc fileprivate func escapeKeyCommands() -> [UIKeyCommand]? {
        (escapeKeyCommands() ?? []) + [EscapeKey.command(action: #selector(escapePressed))]
    }

    @objc func escapePressed() {
        NotificationCenter.default.post(name: EscapeKey.pressed, object: self)
    }
}

