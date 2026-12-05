// file: DeleteAllView.swift
// what: the "delete all data" screen. asks for the pin first, then a final confirm,
//       then erases everything and the app goes back to first-time setup.
//       wrong pins count toward the same 5-try block as the lock screen.
// story: us13

import SwiftUI

struct DeleteAllView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var lock: LockManager
    @Environment(\.dismiss) private var dismiss

    @State private var pin = ""
    @State private var message: String?
    @State private var confirming = false
    @State private var problem: String?

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let lockedOut = lock.lockout.isLockedOut(now: context.date)

                VStack(spacing: 24) {
                    Spacer()
                    Image(systemName: "trash.circle.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.red)
                    Text("enter your pin to delete all data")
                        .font(.title3.bold())
                        .multilineTextAlignment(.center)

                    Group {
                        if lockedOut {
                            Text("too many wrong pins. try again in \(lock.lockout.secondsLeft(now: context.date)) seconds.")
                                .foregroundStyle(.red)
                        } else if let message {
                            Text(message).foregroundStyle(.red)
                        } else {
                            Text("you'll be asked once more before anything is deleted.")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 40)

                    PinPad(pin: $pin, isDisabled: lockedOut, onSubmit: checkPin)
                    Spacer()
                }
                .padding()
            }
            .navigationTitle("delete all data")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("cancel") { dismiss() }
                }
            }
            .alert("delete everything?", isPresented: $confirming) {
                Button("delete everything", role: .destructive, action: deleteEverything)
                Button("cancel", role: .cancel) { dismiss() }
            } message: {
                Text("every workout, meal, sleep entry, weight, template, goal, and your pin will be erased from this phone. this can't be undone.")
            }
            .alert("couldn't delete", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) {
                Button("ok") { problem = nil }
            } message: {
                Text(problem ?? "")
            }
        }
    }

    // step 1: the pin. a right pin opens the final question.
    private func checkPin() {
        let worked = lock.tryPin(pin)
        pin = ""
        if worked {
            message = nil
            confirming = true
        } else if !lock.lockout.isLockedOut(now: Date()) {
            let left = lock.lockout.attemptsLeft
            message = "wrong pin. \(left) \(left == 1 ? "try" : "tries") left."
        }
    }

    // step 2: erase. the app then shows the create-pin screen on its own.
    private func deleteEverything() {
        do {
            try model.deleteAllData()
        } catch {
            problem = "something went wrong. nothing more was deleted. please try again."
        }
    }
}
