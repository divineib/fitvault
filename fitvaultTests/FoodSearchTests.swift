// file: FoodSearchTests.swift
// what: tests the food search call: what gets sent, the timeout, and every error case.
//       uses a fake server and saved json (FoodSampleJSON), so it never calls the real api.
// story: us05

import Foundation
import Testing
@testable import fitvault

struct FoodSearchTests {

    // MARK: helpers

    // a search that answers every request with this status and body, and remembers what it was sent
    final class FakeServer {
        var status = 200
        var body = FoodSampleJSON.search
        var error: Error?
        var requests: [URLRequest] = []

        func search(key: String = "test-key") -> FoodSearch {
            var search = FoodSearch(apiKey: key)
            search.send = { request in
                self.requests.append(request)
                if let error = self.error { throw error }
                let response = HTTPURLResponse(url: request.url!, statusCode: self.status, httpVersion: nil, headerFields: nil)!
                return (Data(self.body.utf8), response)
            }
            return search
        }
    }

    func sampleFoods() throws -> [FoodResult] {
        let response = try JSONDecoder().decode(SearchResponse.self, from: Data(FoodSampleJSON.search.utf8))
        return response.foods.map { $0.toFoodResult() }
    }

    // MARK: what leaves the phone

    @Test func onlyTheSearchTermIsSent() throws {
        let request = FoodSearch(apiKey: "test-key").searchRequest(for: "greek yogurt")
        let parts = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!
        #expect(parts.scheme == "https")
        #expect(parts.host == "api.nal.usda.gov")
        #expect(parts.path == "/fdc/v1/foods/search")
        #expect(parts.queryItems == [
            URLQueryItem(name: "query", value: "greek yogurt"),
            URLQueryItem(name: "pageSize", value: "15"),
        ])
        #expect(request.httpBody == nil)
        #expect(request.httpMethod == "GET")
        // the key goes in a header, not the url
        #expect(request.value(forHTTPHeaderField: "X-Api-Key") == "test-key")
        #expect(request.url!.absoluteString.contains("test-key") == false)
        #expect(request.httpShouldHandleCookies == false)
    }

    @Test func requestsGiveUpQuickly() {
        let search = FoodSearch(apiKey: "test-key")
        #expect(search.searchRequest(for: "rice").timeoutInterval == 5)
        #expect(search.detailsRequest(for: 171515).timeoutInterval == 5)
        #expect(search.detailsRequest(for: 171515).url?.absoluteString == "https://api.nal.usda.gov/fdc/v1/food/171515")
    }

    // MARK: calls

    @Test func searchReturnsFoods() async throws {
        let server = FakeServer()
        let foods = try await server.search().search("  chicken breast ")
        #expect(foods.count == 4)
        #expect(server.requests.count == 1)
        let query = URLComponents(url: server.requests[0].url!, resolvingAgainstBaseURL: false)?.queryItems?.first
        #expect(query?.value == "chicken breast")
    }

    @Test func emptySearchSendsNothing() async throws {
        let server = FakeServer()
        #expect(try await server.search().search("   ").isEmpty)
        #expect(server.requests.isEmpty)
    }

    @Test func srLegacyServingsNeedOneMoreCall() async throws {
        let server = FakeServer()
        server.body = FoodSampleJSON.srLegacyDetails
        let srLegacy = try sampleFoods()[2]
        let servings = try await server.search().servings(for: srLegacy)
        #expect(servings.count == 2)
        #expect(server.requests.first?.url?.path == "/fdc/v1/food/171515")
    }

    @Test func brandedServingsNeedNoCall() async throws {
        let server = FakeServer()
        let chicken = try sampleFoods()[0]
        #expect(try await server.search().servings(for: chicken) == chicken.servings)
        #expect(server.requests.isEmpty)
    }

    // MARK: errors (manual entry always still works, these just pick the message)

    @Test func noKeyMeansNotSetUpAndNothingIsSent() async {
        let server = FakeServer()
        await #expect(throws: FoodSearchProblem.notSetUp) { try await server.search(key: "").search("rice") }
        #expect(server.requests.isEmpty)
    }

    @Test func offlineShowsTheOfflineMessage() async {
        let server = FakeServer()
        server.error = URLError(.notConnectedToInternet)
        await #expect(throws: FoodSearchProblem.offline) { try await server.search().search("rice") }
    }

    @Test func timeoutShowsTheSlowMessage() async {
        let server = FakeServer()
        server.error = URLError(.timedOut)
        await #expect(throws: FoodSearchProblem.tooSlow) { try await server.search().search("rice") }
    }

    @Test func tooManySearchesShowsBusy() async {
        let server = FakeServer()
        server.status = 429
        await #expect(throws: FoodSearchProblem.busy) { try await server.search().search("rice") }
    }

    @Test func refusedKeyIsReported() async {
        let server = FakeServer()
        server.status = 403
        server.body = #"{"error": {"code": "API_KEY_INVALID", "message": "An invalid api_key was supplied."}}"#
        await #expect(throws: FoodSearchProblem.keyRefused) { try await server.search().search("rice") }
    }

    @Test func htmlErrorPageDoesntCrash() async {
        let server = FakeServer()
        server.status = 400
        server.body = FoodSampleJSON.badRequestPage
        await #expect(throws: FoodSearchProblem.failed) { try await server.search().search("rice") }
    }

    @Test func jsonWeCantReadIsAFailure() async {
        let server = FakeServer()
        server.body = "not json"
        await #expect(throws: FoodSearchProblem.failed) { try await server.search().search("rice") }
    }

    @Test func everyProblemMentionsManualEntry() {
        let all: [FoodSearchProblem] = [.notSetUp, .offline, .tooSlow, .busy, .keyRefused, .failed]
        for problem in all {
            #expect(problem.message.contains("type the numbers in yourself"))
        }
    }
}
