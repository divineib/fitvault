// file: FoodSearchView.swift
// what: search the usda food database, pick a food, pick a serving, and fill the add meal form.
//       if search doesn't work, it says why and the user can go back and type the numbers in.
// story: us05

import SwiftUI

struct FoodSearchView: View {
    // called with the food and serving the user picked
    var onPick: (FoodResult, FoodServing) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var term = ""
    @State private var results: [FoodResult] = []
    @State private var searching = false
    @State private var searchedOnce = false
    @State private var problem: String?

    private let search = FoodSearch.fromAppSettings()

    var body: some View {
        NavigationStack {
            List {
                if let problem {
                    Section {
                        Label(problem, systemImage: "exclamationmark.triangle")
                        Button("type the numbers in myself") { dismiss() }
                    }
                }

                ForEach(results) { food in
                    NavigationLink {
                        FoodServingView(food: food, search: search) { serving in
                            onPick(food, serving)
                            dismiss()
                        }
                    } label: {
                        FoodRow(food: food)
                    }
                }
            }
            .overlay {
                if searching {
                    ProgressView("searching...")
                } else if searchedOnce && results.isEmpty && problem == nil {
                    ContentUnavailableView(
                        "no foods found",
                        systemImage: "magnifyingglass",
                        description: Text("try other words, or type the numbers in yourself.")
                    )
                }
            }
            .searchable(text: $term, placement: .navigationBarDrawer(displayMode: .always), prompt: "search foods, like banana")
            .onSubmit(of: .search) {
                Task { await runSearch() }
            }
            .navigationTitle("search food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("cancel") { dismiss() }
                }
            }
        }
    }

    // searches only when the user taps search on the keyboard, to stay under the usda's rate limit
    private func runSearch() async {
        searching = true
        problem = nil
        do {
            results = try await search.search(term)
        } catch let searchProblem as FoodSearchProblem {
            results = []
            problem = searchProblem.message
        } catch {
            results = []
            problem = FoodSearchProblem.failed.message
        }
        searching = false
        searchedOnce = true
    }
}

// one food in the results, like "chicken breast · giant eagle · 165 kcal, 20.4 g protein per 100 g"
struct FoodRow: View {
    let food: FoodResult

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(food.name).font(.headline)
            if let brand = food.brand {
                Text(brand).font(.subheadline).foregroundStyle(.secondary)
            }
            Text(FoodText.per100g(food))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

// pick how much you ate, see the numbers, and use them
struct FoodServingView: View {
    let food: FoodResult
    let search: FoodSearch
    var onUse: (FoodServing) -> Void

    @State private var servings: [FoodServing]
    // which serving is picked: its place in the list, or -1 for custom grams
    @State private var choice = 0
    @State private var customGrams = ""
    @State private var loadingServings = false

    @FocusState private var typing: Bool

    init(food: FoodResult, search: FoodSearch, onUse: @escaping (FoodServing) -> Void) {
        self.food = food
        self.search = search
        self.onUse = onUse
        _servings = State(initialValue: food.servingChoices)
    }

    // the serving that's picked right now (nil if custom grams aren't a valid number yet)
    private var serving: FoodServing? {
        if choice == -1 { return FoodServing.custom(customGrams) }
        return servings.indices.contains(choice) ? servings[choice] : nil
    }

    var body: some View {
        Form {
            Section("serving") {
                Picker("serving", selection: $choice) {
                    ForEach(servings.indices, id: \.self) { index in
                        Text(servings[index].name).tag(index)
                    }
                    Text("custom grams").tag(-1)
                }
                .pickerStyle(.inline)
                .labelsHidden()

                if choice == -1 {
                    HStack {
                        Text("amount")
                        Spacer()
                        TextField("0", text: $customGrams)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 90)
                            .focused($typing)
                        Text("g").foregroundStyle(.secondary)
                    }
                }

                if loadingServings {
                    HStack {
                        ProgressView()
                        Text("loading more servings...").foregroundStyle(.secondary)
                    }
                }
            }

            if let serving {
                let numbers = food.nutrition(for: serving)
                Section {
                    numberRow("calories", numbers.calories.map { "\($0) kcal" })
                    numberRow("protein", numbers.proteinGrams.map { "\(GramsText.format($0)) g" })
                    numberRow("carbs", numbers.carbsGrams.map { "\(GramsText.format($0)) g" })
                    numberRow("fat", numbers.fatGrams.map { "\(GramsText.format($0)) g" })
                } header: {
                    Text("for this serving")
                } footer: {
                    if numbers.calories == nil || numbers.proteinGrams == nil {
                        Text("the usda doesn't list every number for this food. you can type the missing ones in.")
                    }
                }
            }

            Section {
                Button("use this food") {
                    if let serving { onUse(serving) }
                }
                .disabled(serving == nil)
            }
        }
        .navigationTitle(food.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("done") { typing = false }
            }
        }
        .task {
            await loadMoreServings()
        }
    }

    private func numberRow(_ label: String, _ value: String?) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value ?? "not listed").foregroundStyle(.secondary)
        }
    }

    // sr legacy and foundation foods need one more call for their servings.
    // if it fails, 100 g and custom grams still work.
    private func loadMoreServings() async {
        guard food.needsDetails else { return }
        loadingServings = true
        let more = (try? await search.servings(for: food)) ?? []
        servings = [.hundredGrams] + more
        loadingServings = false
    }
}

enum FoodText {
    // "165 kcal · 20.4 g protein per 100 g"
    static func per100g(_ food: FoodResult) -> String {
        let calories = food.caloriesPer100g.map { "\(Int($0.rounded())) kcal" } ?? "calories not listed"
        let protein = food.proteinPer100g.map { "\(GramsText.format($0)) g protein" } ?? "protein not listed"
        return "\(calories) · \(protein) per 100 g"
    }
}
