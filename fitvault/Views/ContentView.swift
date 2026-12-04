// file: ContentView.swift
// what: the main screen once unlocked: home, workouts, meals, body, and settings tabs.
// story: us01, us02, us03, us04, us07, us09, us10

import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            // us07: today at a glance
            HomeView()
                .tabItem { Label("home", systemImage: "house") }

            WorkoutListView()
                .tabItem { Label("workouts", systemImage: "dumbbell") }

            MealListView()
                .tabItem { Label("meals", systemImage: "fork.knife") }

            BodyView()
                .tabItem { Label("body", systemImage: "figure") }

            SettingsView()
                .tabItem { Label("settings", systemImage: "gearshape") }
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
}
