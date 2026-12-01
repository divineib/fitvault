// file: BodyView.swift
// what: the body tab. links to the sleep log, with the latest night shown on the row.
// story: us09

import SwiftUI

struct BodyView: View {
    @EnvironmentObject var sleep: SleepStore

    var body: some View {
        NavigationStack {
            List {
                NavigationLink {
                    SleepListView()
                } label: {
                    LabeledContent {
                        Text(latestSleep)
                    } label: {
                        Label("sleep", systemImage: "bed.double")
                    }
                }
            }
            .navigationTitle("body")
        }
    }

    // the newest night, like "today · 7.5 h", or "nothing yet"
    private var latestSleep: String {
        guard let latest = sleep.entries.first else { return "nothing yet" }
        return "\(SleepWords.dayName(latest)) · \(SleepText.text(latest.hours)) h"
    }
}
