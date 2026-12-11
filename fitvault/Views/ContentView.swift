// file: ContentView.swift
// what: the main screen once unlocked: home, workouts, meals, body, and settings tabs.
// story: us01, us02, us03, us04, us07, us09, us10, us18

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        // us18: the selected tab lives in the app model, so it's the same after unlocking
        TabView(selection: $model.selectedTab) {
            // us07: today at a glance
            HomeView()
                .tabItem { Label("home", systemImage: "house") }
                .tag(AppTab.home)

            WorkoutListView()
                .tabItem { Label("workouts", systemImage: "dumbbell") }
                .tag(AppTab.workouts)

            MealListView()
                .tabItem { Label("meals", systemImage: "fork.knife") }
                .tag(AppTab.meals)

            BodyView()
                .tabItem { Label("body", systemImage: "figure") }
                .tag(AppTab.body)

            SettingsView()
                .tabItem { Label("settings", systemImage: "gearshape") }
                .tag(AppTab.settings)
        }
    }
}

#Preview {
    let model = AppModel()
    return ContentView()
        .environmentObject(model)
        .environmentObject(model.lock!)
        .environmentObject(model.workouts!)
        .environmentObject(model.goals!)
        .environmentObject(model.meals!)
        .environmentObject(model.sleep!)
        .environmentObject(model.weight!)
        .environmentObject(model.templates!)
        .environmentObject(model.reminders!)
}
