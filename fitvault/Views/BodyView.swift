// file: BodyView.swift
// what: the body tab. links to the sleep log and the weight log, with the latest of each on its row.
// story: us09, us10

import SwiftUI

struct BodyView: View {
    @EnvironmentObject var sleep: SleepStore
    @EnvironmentObject var weight: WeightStore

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

                NavigationLink {
                    WeightListView()
                } label: {
                    LabeledContent {
                        Text(latestWeight)
                    } label: {
                        Label("weight", systemImage: "scalemass")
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

    // the newest weight, like "182.4 lbs", or "nothing yet"
    private var latestWeight: String {
        guard let latest = weight.entries.first else { return "nothing yet" }
        return BodyWeightText.weight(latest.pounds, unit: weight.unit)
    }
}
