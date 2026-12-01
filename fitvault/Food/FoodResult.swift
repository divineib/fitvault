// file: FoodResult.swift
// what: one food from the usda search, the ways to measure it (servings),
//       and the math that turns its per-100 g numbers into numbers for one serving.
//       also reads the usda json (see docs/spike-usda-api.md for where everything is).
// story: us05

import Foundation

// one way to measure a food, like "1 cup, chopped (140 g)"
struct FoodServing: Equatable, Hashable {
    var name: String
    // how many grams this serving is. (for drinks the usda counts ml the same way, per 100 ml.)
    var grams: Double

    static let hundredGrams = FoodServing(name: "100 g", grams: 100)

    // the most grams we let someone type for a custom serving (catches typos)
    static let maxCustomGrams = 2_000.0

    // a serving the user typed in grams. nil if it isn't a number from just above 0 to 2000.
    static func custom(_ text: String) -> FoodServing? {
        let trimmed = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let grams = Double(trimmed), grams > 0, grams <= maxCustomGrams else { return nil }
        return FoodServing(name: "\(GramsText.format(grams)) g", grams: grams)
    }
}

// the numbers for one serving. nil means the usda doesn't list it for this food.
struct FoodNutrition: Equatable {
    var calories: Int?
    var proteinGrams: Double?
    var carbsGrams: Double?
    var fatGrams: Double?
}

// a food from the search. every nutrient is per 100 g, like the usda gives it.
struct FoodResult: Identifiable, Equatable {
    var id: Int               // the usda fdcId
    var name: String
    var brand: String?
    var dataType: String      // "Branded", "Survey (FNDDS)", "SR Legacy", or "Foundation"
    var caloriesPer100g: Double?
    var proteinPer100g: Double?
    var carbsPer100g: Double?
    var fatPer100g: Double?
    var servings: [FoodServing] = []   // the food's own servings (can be empty)

    // sr legacy and foundation foods don't list servings in search results,
    // so we ask the usda for that food's details when one is picked
    var needsDetails: Bool { dataType == "SR Legacy" || dataType == "Foundation" }

    // what the serving picker shows: 100 g first, then the food's own servings
    var servingChoices: [FoodServing] { [.hundredGrams] + servings }

    // per-serving value = per-100 g value × serving grams ÷ 100
    func nutrition(for serving: FoodServing) -> FoodNutrition {
        func scaled(_ per100g: Double?) -> Double? {
            guard let per100g else { return nil }
            return per100g * serving.grams / 100
        }
        return FoodNutrition(
            calories: scaled(caloriesPer100g).map { Int($0.rounded()) },
            proteinGrams: scaled(proteinPer100g).map(FoodResult.oneDecimal),
            carbsGrams: scaled(carbsPer100g).map(FoodResult.oneDecimal),
            fatGrams: scaled(fatPer100g).map(FoodResult.oneDecimal)
        )
    }

    // 57.936 becomes 57.9
    static func oneDecimal(_ value: Double) -> Double {
        (value * 10).rounded() / 10
    }
}

extension MealForm {
    // fills the add meal form from a food the user picked. numbers the usda
    // doesn't list are left blank so the user can type them in.
    mutating func fill(with food: FoodResult, serving: FoodServing) {
        let numbers = food.nutrition(for: serving)
        name = food.name
        calories = numbers.calories.map { String($0) } ?? ""
        protein = numbers.proteinGrams.map(GramsText.format) ?? ""
        carbs = numbers.carbsGrams.map(GramsText.format) ?? ""
        fat = numbers.fatGrams.map(GramsText.format) ?? ""
    }
}

// MARK: reading the usda json

// the usda nutrient ids we use
enum NutrientID {
    static let calories = 1008
    static let caloriesAtwaterGeneral = 2047    // foundation foods only have these two
    static let caloriesAtwaterSpecific = 2048
    static let protein = 1003
    static let fat = 1004
    static let carbs = 1005
}

// the parts of the search json we use. almost everything is optional
// because each food type fills in different fields.
struct SearchResponse: Decodable {
    var foods: [SearchFood]
}

struct SearchFood: Decodable {
    var fdcId: Int
    var description: String
    var dataType: String?
    var brandOwner: String?
    var brandName: String?
    var servingSize: Double?
    var servingSizeUnit: String?
    var householdServingFullText: String?
    var foodMeasures: [FoodMeasure]?
    var foodNutrients: [SearchNutrient]?

    struct FoodMeasure: Decodable {
        var disseminationText: String?
        var gramWeight: Double?
    }

    struct SearchNutrient: Decodable {
        var nutrientId: Int?
        var unitName: String?
        var value: Double?
    }

    // turns the json into the food the app uses
    func toFoodResult() -> FoodResult {
        let nutrients = foodNutrients ?? []
        // pick calories by id and unit, never by the name "Energy" (sr legacy also lists kJ)
        let calories = SearchFood.value(in: nutrients, id: NutrientID.calories, unit: "kcal")
            ?? SearchFood.value(in: nutrients, id: NutrientID.caloriesAtwaterGeneral, unit: "kcal")
            ?? SearchFood.value(in: nutrients, id: NutrientID.caloriesAtwaterSpecific, unit: "kcal")
        let brand = brandName ?? brandOwner
        return FoodResult(
            id: fdcId,
            name: description.lowercased(),
            brand: brand.map { $0.lowercased() },
            dataType: dataType ?? "",
            caloriesPer100g: calories,
            proteinPer100g: SearchFood.value(in: nutrients, id: NutrientID.protein, unit: "g"),
            carbsPer100g: SearchFood.value(in: nutrients, id: NutrientID.carbs, unit: "g"),
            fatPer100g: SearchFood.value(in: nutrients, id: NutrientID.fat, unit: "g"),
            servings: servings()
        )
    }

    // the servings listed right in the search results
    private func servings() -> [FoodServing] {
        var list: [FoodServing] = []

        // branded foods: one serving size from the label, like 284 g
        if let size = servingSize, size > 0,
           let unit = servingSizeUnit?.lowercased(), ["g", "grm", "ml", "mlt"].contains(unit) {
            let unitText = unit.hasPrefix("m") ? "ml" : "g"
            let label = householdServingFullText?.lowercased() ?? "1 serving"
            list.append(FoodServing(name: "\(label) (\(GramsText.format(size)) \(unitText))", grams: size))
        }

        // survey foods: a list of measures, like "1 oz, cooked" = 28.35 g
        for measure in foodMeasures ?? [] {
            guard let text = measure.disseminationText, !text.isEmpty, text != "Quantity not specified",
                  let grams = measure.gramWeight, grams > 0 else { continue }
            list.append(FoodServing(name: "\(text.lowercased()) (\(GramsText.format(grams)) g)", grams: grams))
        }
        return list
    }

    // finds one nutrient's value by its id. the unit must match when the json gives one.
    static func value(in nutrients: [SearchNutrient], id: Int, unit: String) -> Double? {
        nutrients.first { nutrient in
            nutrient.nutrientId == id
                && nutrient.value != nil
                && (nutrient.unitName == nil || nutrient.unitName?.lowercased() == unit)
        }?.value
    }
}

// the part of the details json (/food/{fdcId}) we use: the food's servings
struct FoodDetails: Decodable {
    var foodPortions: [FoodPortion]?

    struct FoodPortion: Decodable {
        var amount: Double?
        var value: Double?
        var modifier: String?
        var portionDescription: String?
        var gramWeight: Double?
        var measureUnit: MeasureUnit?

        struct MeasureUnit: Decodable {
            var name: String?
        }

        // a readable name, like "1 cup, chopped or diced". nil if there's nothing to show.
        var label: String? {
            if let text = portionDescription, !text.isEmpty, text != "Quantity not specified" {
                return text.lowercased()
            }
            var parts = [GramsText.format(amount ?? value ?? 1)]
            if let unit = measureUnit?.name, !unit.isEmpty, unit != "undetermined" {
                parts.append(unit)
            }
            if let modifier, !modifier.isEmpty {
                parts.append(modifier)
            }
            // just a number on its own isn't a serving name
            return parts.count > 1 ? parts.joined(separator: " ").lowercased() : nil
        }
    }

    // the servings, like "1 cup, chopped or diced (140 g)"
    var servings: [FoodServing] {
        (foodPortions ?? []).compactMap { portion in
            guard let label = portion.label, let grams = portion.gramWeight, grams > 0 else { return nil }
            return FoodServing(name: "\(label) (\(GramsText.format(grams)) g)", grams: grams)
        }
    }
}
