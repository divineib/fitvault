// file: FoodDataTests.swift
// what: tests reading the usda json: picking the right calories, servings,
//       the per-serving math, and filling the meal form.
//       uses saved json (FoodSampleJSON), so it never calls the real api.
// story: us05

import Foundation
import Testing
@testable import fitvault

struct FoodDataTests {

    // MARK: helpers

    func sampleFoods() throws -> [FoodResult] {
        let response = try JSONDecoder().decode(SearchResponse.self, from: Data(FoodSampleJSON.search.utf8))
        return response.foods.map { $0.toFoodResult() }
    }

    // MARK: reading the json

    @Test func brandedFoodIsRead() throws {
        let chicken = try sampleFoods()[0]
        #expect(chicken.id == 2187885)
        #expect(chicken.name == "chicken breast")
        #expect(chicken.brand == "giant eagle, inc.")
        #expect(chicken.caloriesPer100g == 165)
        #expect(chicken.proteinPer100g == 20.4)
        #expect(chicken.fatPer100g == 8.1)
        #expect(chicken.carbsPer100g == 1.06)
        #expect(chicken.servings == [FoodServing(name: "1 chicken breast (284 g)", grams: 284)])
        #expect(chicken.needsDetails == false)
    }

    @Test func surveyFoodListsItsMeasures() throws {
        let bread = try sampleFoods()[1]
        // "quantity not specified" is skipped
        #expect(bread.servings.count == 2)
        #expect(bread.servings[0] == FoodServing(name: "1 medium slice (60 g)", grams: 60))
        #expect(bread.servings[1].name.hasPrefix("1 oz ("))
        #expect(bread.servings[1].grams == 28.35)
    }

    @Test func caloriesAreNeverReadFromKilojoules() throws {
        let srLegacy = try sampleFoods()[2]
        #expect(srLegacy.caloriesPer100g == 165)
        #expect(srLegacy.needsDetails)
    }

    @Test func foundationFoodsFallBackToAtwaterCalories() throws {
        let apple = try sampleFoods()[3]
        #expect(apple.caloriesPer100g == 64.7)
        #expect(apple.needsDetails)
        #expect(apple.servings.isEmpty)
    }

    @Test func detailsGiveServings() throws {
        let srLegacy = try JSONDecoder().decode(FoodDetails.self, from: Data(FoodSampleJSON.srLegacyDetails.utf8))
        // the row with 0 grams is skipped
        #expect(srLegacy.servings == [
            FoodServing(name: "1 cup, chopped or diced (140 g)", grams: 140),
            FoodServing(name: "3 oz (85 g)", grams: 85),
        ])

        let foundation = try JSONDecoder().decode(FoodDetails.self, from: Data(FoodSampleJSON.foundationDetails.utf8))
        #expect(foundation.servings == [FoodServing(name: "1 large (192 g)", grams: 192)])
    }

    // MARK: servings and math

    @Test func servingChoicesStartWith100Grams() throws {
        let chicken = try sampleFoods()[0]
        #expect(chicken.servingChoices.first == .hundredGrams)
        #expect(chicken.servingChoices.count == 2)
    }

    @Test func numbersScaleWithTheServing() throws {
        let chicken = try sampleFoods()[0]
        #expect(chicken.nutrition(for: .hundredGrams) == FoodNutrition(calories: 165, proteinGrams: 20.4, carbsGrams: 1.1, fatGrams: 8.1))

        // 165 × 284 ÷ 100 = 468.6, and 20.4 × 2.84 = 57.936
        let whole = chicken.nutrition(for: chicken.servings[0])
        #expect(whole.calories == 469)
        #expect(whole.proteinGrams == 57.9)
    }

    @Test func missingNumbersStayMissing() throws {
        let apple = try sampleFoods()[3]
        let numbers = apple.nutrition(for: .hundredGrams)
        #expect(numbers.calories == 65)
        #expect(numbers.carbsGrams == nil)
        #expect(numbers.fatGrams == nil)
    }

    @Test func customGramsMustBeSensible() {
        #expect(FoodServing.custom("150") == FoodServing(name: "150 g", grams: 150))
        #expect(FoodServing.custom(" 12,5 ") == FoodServing(name: "12.5 g", grams: 12.5))
        for bad in ["", "0", "-5", "lots", "2001"] {
            #expect(FoodServing.custom(bad) == nil)
        }
    }

    // MARK: filling the meal form

    @Test func pickingAFoodFillsTheMealForm() throws {
        let chicken = try sampleFoods()[0]
        var form = MealForm()
        form.fill(with: chicken, serving: chicken.servings[0])
        #expect(form.name == "chicken breast")
        #expect(form.calories == "469")
        #expect(form.protein == "57.9")
        #expect(form.fat == "23")

        // the filled form saves like a typed one
        let meal = try form.makeMeal()
        #expect(meal.calories == 469)
        #expect(meal.proteinGrams == 57.9)
    }

    @Test func numbersTheUsdaDoesntListAreLeftBlank() throws {
        let apple = try sampleFoods()[3]
        var form = MealForm()
        form.carbs = "99"
        form.fill(with: apple, serving: .hundredGrams)
        #expect(form.calories == "65")
        #expect(form.carbs == "")
        #expect(form.fat == "")
    }
}
