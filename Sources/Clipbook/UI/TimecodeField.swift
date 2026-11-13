import AppKit
import ClipbookKit
import SwiftUI

/// A text field that treats the arrow keys as one-second timestamp steps.
/// The field editor receives key commands on macOS, so its delegate handles
/// them while ordinary typing and text selection remain native.
struct TimecodeField: NSViewRepresentable {
    @Binding var text: String
    let maximum: Double?
    let accessibilityLabel: String

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        field.bezelStyle = .roundedBezel
        field.placeholderString = "mm:ss"
        field.alignment = .right
        field.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        field.setAccessibilityLabel(accessibilityLabel)
        field.delegate = context.coordinator
        field.stringValue = text
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        context.coordinator.parent = self
        field.setAccessibilityLabel(accessibilityLabel)
        if field.currentEditor() == nil && field.stringValue != text {
            field.stringValue = text
        }
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: TimecodeField

        init(_ parent: TimecodeField) { self.parent = parent }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            parent.text = field.stringValue
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            let step: Int
            if selector == #selector(NSResponder.moveUp(_:)) { step = 1 }
            else if selector == #selector(NSResponder.moveDown(_:)) { step = -1 }
            else { return false }

            let value = Timecode.stepped(textView.string, by: step, maximum: parent.maximum)
            textView.string = value
            textView.setSelectedRange(NSRange(location: 0, length: (value as NSString).length))
            parent.text = value
            return true
        }
    }
}
