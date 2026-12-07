// file: SmallHelpers.swift
// what: small shared pieces used by several screens:
//       - an alert that shows when something couldn't be saved or deleted
//       - selecting a whole number when a number box is tapped, so it can be retyped
// story: us18

import SwiftUI
import UIKit

extension View {
    // shows "something went wrong" with the message while problem isn't nil
    func problemAlert(_ problem: Binding<String?>) -> some View {
        alert(
            "something went wrong",
            isPresented: Binding(get: { problem.wrappedValue != nil }, set: { if !$0 { problem.wrappedValue = nil } })
        ) {
            Button("ok") { problem.wrappedValue = nil }
        } message: {
            Text(problem.wrappedValue ?? "")
        }
    }

    // when a number box on this screen is tapped, select everything in it,
    // so typing replaces the old number instead of adding to it
    func selectsWholeNumberOnTap() -> some View {
        onReceive(NotificationCenter.default.publisher(for: UITextField.textDidBeginEditingNotification)) { note in
            guard let field = note.object as? UITextField, NumberBoxes.isNumberBox(field.keyboardType) else { return }
            // wait one moment, so ios has placed the cursor first
            DispatchQueue.main.async { field.selectAll(nil) }
        }
    }
}

enum NumberBoxes {
    // the keyboards the app uses for number boxes (not for names)
    static func isNumberBox(_ keyboard: UIKeyboardType) -> Bool {
        [.numberPad, .decimalPad, .numbersAndPunctuation].contains(keyboard)
    }
}

// us18: the message shown when deleting fails, instead of failing silently
enum DeleteProblem {
    static let message = "it couldn't be deleted. please try again."
}
