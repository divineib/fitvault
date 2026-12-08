// file: HomeView.swift
// what: the home tab. today's calories and protein next to the daily goals with progress
//       bars, and whether a workout was logged today. it reads the same stores the other
//       tabs save to, so it changes as soon as something new is logged.
// story: us07, us11

import SwiftUI

struct HomeView: View {
    @EnvironmentObject var meals: MealStore
    @EnvironmentObject var goals: GoalsStore
    @EnvironmentObject var workouts: WorkoutStore

    // the day being shown. it moves to the new day at midnight, and when the tab opens.
    @State private var today = Date()

    private var summary: DashboardSummary {
        DashboardSummary.make(totals: meals.totals(on: today), goals: goals.goals, workouts: workouts.workouts, day: today)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ProgressRow(title: "calories", progress: summary.calories, systemImage: "flame")
                    ProgressRow(title: "protein", progress: summary.protein, systemImage: "fork.knife")
                } header: {
                    Text("today, \(today.formatted(.dateTime.month(.abbreviated).day()).lowercased())")
                } footer: {
                    if goals.goals.calories == nil || goals.goals.proteinGrams == nil {
                        Text("set daily goals in settings to see how close you are.")
                    }
                }

                // us11: trends over the last 7 or 30 days
                Section("trends") {
                    NavigationLink {
                        ChartsView()
                    } label: {
                        Label("progress charts", systemImage: "chart.xyaxis.line")
                    }
                }

                Section("training") {
                    Label {
                        Text(summary.workoutText)
                    } icon: {
                        Image(systemName: summary.workoutLogged ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(summary.workoutLogged ? .green : .secondary)
                    }
                }
            }
            .navigationTitle("home")
            .onAppear { today = Date() }
            // ios sends this at midnight (and when the time zone or clock changes)
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                today = Date()
            }
        }
    }
}

// one goal: its name, current / goal, what's left, and a progress bar
struct ProgressRow: View {
    let title: String
    let progress: GoalProgress
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(title, systemImage: systemImage)
                    .font(.headline)
                Spacer()
                Text(progress.text)
                    .font(.subheadline)
                    .monospacedDigit()
            }
            if let fraction = progress.fraction {
                ProgressView(value: fraction)
                    .tint(fraction >= 1 ? .green : .accentColor)
                    .accessibilityValue(progress.text)
            }
            if let left = progress.leftText {
                Text(left)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
