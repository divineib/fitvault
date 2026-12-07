// file: SecurityView.swift
// what: shows the security checks passing, plus proof that data survives restarts.
// story: us01, us02, us18

import SwiftUI

struct SecurityView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var lock: LockManager
    @State private var checks: [SecurityCheck] = []

    var body: some View {
        List {
            Section("checks") {
                ForEach(checks) { check in
                    Label {
                        Text(check.title)
                    } icon: {
                        Image(systemName: check.passed ? "checkmark.shield.fill" : "xmark.shield.fill")
                            .foregroundStyle(check.passed ? .green : .red)
                    }
                }
            }

            Section("details") {
                LabeledContent("encryption", value: "sqlcipher \(model.database?.cipherVersion() ?? "?")")
                LabeledContent("key size", value: "256-bit, random")
                LabeledContent("pin hashing", value: "pbkdf2-sha256, \(PinHasher.defaultIterations / 1000)k rounds")
                LabeledContent("vault opened", value: CountText.times(model.launchCount))
            }

            Section {
                Text("your data is saved in an encrypted database on this phone. the key is made on first launch and kept in the keychain. there are no accounts and no servers.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        // us18: extra room at the bottom so the tab bar doesn't cover the last note
        .contentMargins(.bottom, 80, for: .scrollContent)
        .navigationTitle("security")
        .onAppear {
            if let database = model.database {
                checks = SecurityChecks.run(database: database, lock: lock)
            }
        }
    }
}

// us18: "1 time", "2 times"
enum CountText {
    static func times(_ count: Int) -> String {
        count == 1 ? "1 time" : "\(count) times"
    }
}
