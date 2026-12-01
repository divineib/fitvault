// file: FoodSearch.swift
// what: asks the usda fooddata central api for foods. only the search words
//       (and the api key) are sent, nothing from the user's logs.
// story: us05

import Foundation

// what went wrong, with the message the app shows. manual entry always still works.
enum FoodSearchProblem: Error, Equatable {
    case notSetUp     // no api key in the build
    case offline      // no internet
    case tooSlow      // no answer within the timeout
    case busy         // too many searches (http 429)
    case keyRefused   // the usda didn't accept the api key (http 401 or 403)
    case failed       // anything else, like http 400 or json we can't read

    var message: String {
        switch self {
        case .notSetUp: return "food search isn't set up yet. you can still type the numbers in yourself."
        case .offline: return "you're offline. you can still type the numbers in yourself."
        case .tooSlow: return "the food database took too long to answer. try again, or type the numbers in yourself."
        case .busy: return "search is busy, try again soon. you can still type the numbers in yourself."
        case .keyRefused: return "food search isn't working right now (the api key was refused). you can still type the numbers in yourself."
        case .failed: return "food search isn't working right now. try again, or type the numbers in yourself."
        }
    }
}

struct FoodSearch {
    static let searchAddress = "https://api.nal.usda.gov/fdc/v1/foods/search"
    static let detailsAddress = "https://api.nal.usda.gov/fdc/v1/food/"

    // the spike found 10 results is about 72 kb. the default 50 is almost 1 mb.
    static let pageSize = 15
    // give up after 5 seconds so the user isn't left waiting
    static let timeout: TimeInterval = 5

    // an ephemeral session: no cookies, and nothing (like search words) is cached on disk
    static let session = URLSession(configuration: .ephemeral)

    var apiKey: String

    // sends a request and returns the answer. tests swap this out so they never call the real api.
    var send: (URLRequest) async throws -> (Data, URLResponse) = { request in
        try await FoodSearch.session.data(for: request)
    }

    // the search with the key from the build settings (Config/secrets.xcconfig)
    static func fromAppSettings() -> FoodSearch {
        let key = Bundle.main.object(forInfoDictionaryKey: "USDAAPIKey") as? String ?? ""
        let trimmed = key.trimmingCharacters(in: .whitespaces)
        // the placeholder from secrets.example.xcconfig counts as no key
        return FoodSearch(apiKey: trimmed == "paste_your_api_key_here" ? "" : trimmed)
    }

    // MARK: requests

    // the url only holds the search words and the page size. the key goes in a header.
    func searchRequest(for term: String) -> URLRequest {
        var parts = URLComponents(string: FoodSearch.searchAddress)!
        parts.queryItems = [
            URLQueryItem(name: "query", value: term),
            URLQueryItem(name: "pageSize", value: String(FoodSearch.pageSize)),
        ]
        return request(for: parts.url!)
    }

    // the details for one food, which hold its servings
    func detailsRequest(for id: Int) -> URLRequest {
        request(for: URL(string: FoodSearch.detailsAddress + String(id))!)
    }

    private func request(for url: URL) -> URLRequest {
        var request = URLRequest(url: url, timeoutInterval: FoodSearch.timeout)
        request.setValue(apiKey, forHTTPHeaderField: "X-Api-Key")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpShouldHandleCookies = false
        return request
    }

    // MARK: calls

    // searches for foods. an empty search returns no foods and sends nothing.
    func search(_ term: String) async throws -> [FoodResult] {
        let trimmed = term.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return [] }
        let data = try await load(searchRequest(for: trimmed))
        guard let response = try? JSONDecoder().decode(SearchResponse.self, from: data) else {
            throw FoodSearchProblem.failed
        }
        return response.foods.map { $0.toFoodResult() }
    }

    // the food's own servings. sr legacy and foundation foods need one more call for these.
    func servings(for food: FoodResult) async throws -> [FoodServing] {
        if !food.needsDetails { return food.servings }
        let data = try await load(detailsRequest(for: food.id))
        guard let details = try? JSONDecoder().decode(FoodDetails.self, from: data) else {
            throw FoodSearchProblem.failed
        }
        return details.servings
    }

    // sends the request and checks the answer before anyone tries to read the json
    private func load(_ request: URLRequest) async throws -> Data {
        if apiKey.isEmpty { throw FoodSearchProblem.notSetUp }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await send(request)
        } catch let error as URLError {
            throw FoodSearch.problem(for: error)
        } catch {
            throw FoodSearchProblem.failed
        }

        try FoodSearch.checkStatus(of: response)
        return data
    }

    // the usda sends an html page (not json) for a bad request, so check the status code first
    static func checkStatus(of response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { throw FoodSearchProblem.failed }
        switch http.statusCode {
        case 200..<300: return
        case 401, 403: throw FoodSearchProblem.keyRefused
        case 429: throw FoodSearchProblem.busy
        default: throw FoodSearchProblem.failed
        }
    }

    // turns a network error into a message we can show
    static func problem(for error: URLError) -> FoodSearchProblem {
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed,
             .cannotFindHost, .cannotConnectToHost, .internationalRoamingOff:
            return .offline
        case .timedOut:
            return .tooSlow
        default:
            return .failed
        }
    }
}
