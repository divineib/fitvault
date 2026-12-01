// file: FoodSampleJSON.swift
// what: saved usda answers (trimmed, shaped like the ones in docs/spike-usda-api.md),
//       so the food search tests never call the real api.
// story: us05

enum FoodSampleJSON {
    // one food of each type: branded, survey, sr legacy (with kJ listed first), and foundation (no 1008)
    static let search = """
    {
      "totalHits": 21658,
      "currentPage": 1,
      "totalPages": 2166,
      "foods": [
        {
          "fdcId": 2187885,
          "description": "CHICKEN BREAST",
          "dataType": "Branded",
          "brandOwner": "Giant Eagle, Inc.",
          "servingSize": 284.0,
          "servingSizeUnit": "g",
          "householdServingFullText": "1 CHICKEN BREAST",
          "foodMeasures": [],
          "foodNutrients": [
            { "nutrientId": 1008, "nutrientNumber": "208", "nutrientName": "Energy", "unitName": "KCAL", "value": 165 },
            { "nutrientId": 1003, "nutrientNumber": "203", "nutrientName": "Protein", "unitName": "G", "value": 20.4 },
            { "nutrientId": 1004, "nutrientNumber": "204", "nutrientName": "Total lipid (fat)", "unitName": "G", "value": 8.1 },
            { "nutrientId": 1005, "nutrientNumber": "205", "nutrientName": "Carbohydrate, by difference", "unitName": "G", "value": 1.06 }
          ]
        },
        {
          "fdcId": 2340758,
          "description": "Bread, white",
          "dataType": "Survey (FNDDS)",
          "foodMeasures": [
            { "disseminationText": "1 medium slice", "gramWeight": 60 },
            { "disseminationText": "Quantity not specified", "gramWeight": 30 },
            { "disseminationText": "1 oz", "gramWeight": 28.35 }
          ],
          "foodNutrients": [
            { "nutrientId": 1008, "unitName": "KCAL", "value": 270 },
            { "nutrientId": 1003, "unitName": "G", "value": 9.4 }
          ]
        },
        {
          "fdcId": 171515,
          "description": "Chicken, broilers or fryers, breast, meat only, cooked, roasted",
          "dataType": "SR Legacy",
          "foodNutrients": [
            { "nutrientId": 1062, "nutrientName": "Energy", "unitName": "kJ", "value": 690 },
            { "nutrientId": 1008, "nutrientName": "Energy", "unitName": "KCAL", "value": 165 },
            { "nutrientId": 1003, "unitName": "G", "value": 31.0 }
          ]
        },
        {
          "fdcId": 1750340,
          "description": "Apples, fuji, with skin, raw",
          "dataType": "Foundation",
          "foodNutrients": [
            { "nutrientId": 2047, "nutrientName": "Energy (Atwater General Factors)", "unitName": "KCAL", "value": 64.7 },
            { "nutrientId": 2048, "nutrientName": "Energy (Atwater Specific Factors)", "unitName": "KCAL", "value": 63.0 },
            { "nutrientId": 1003, "unitName": "G", "value": 0.15 }
          ]
        }
      ]
    }
    """

    // the servings part of /food/171515 (sr legacy style: modifier holds the name)
    static let srLegacyDetails = """
    {
      "fdcId": 171515,
      "dataType": "SR Legacy",
      "foodPortions": [
        { "amount": 1.0, "gramWeight": 140, "modifier": "cup, chopped or diced", "measureUnit": { "name": "undetermined" } },
        { "amount": 3.0, "gramWeight": 85, "modifier": "oz", "measureUnit": { "name": "undetermined" } },
        { "amount": 1.0, "gramWeight": 0, "modifier": "bad row with no weight", "measureUnit": { "name": "undetermined" } }
      ]
    }
    """

    // foundation style: the unit has a real name
    static let foundationDetails = """
    {
      "fdcId": 1750340,
      "dataType": "Foundation",
      "foodPortions": [
        { "value": 1.0, "gramWeight": 192, "modifier": "", "measureUnit": { "name": "large" } }
      ]
    }
    """

    // what the usda sends for a badly formatted request: html, not json
    static let badRequestPage = "<html><body><h1>400 Bad Request</h1></body></html>"
}
