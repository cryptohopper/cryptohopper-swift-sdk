import Foundation

/// `client.tournaments` — trading competitions.
public struct TournamentsResource {
    let transport: Transport

    public func list(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/tournaments/gettournaments", query: params.isEmpty ? nil : params)
    }

    public func active() async throws -> Any? {
        try await transport.request(method: "GET", path: "/tournaments/active")
    }

    public func get(_ tournamentId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/tournaments/gettournament", query: ["tournament_id": tournamentId])
    }

    public func search(_ query: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/tournaments/search", query: ["q": query])
    }

    public func trades(_ tournamentId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/tournaments/trades", query: ["tournament_id": tournamentId])
    }

    public func stats(_ tournamentId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/tournaments/stats", query: ["tournament_id": tournamentId])
    }

    public func activity(_ tournamentId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/tournaments/activity", query: ["tournament_id": tournamentId])
    }

    public func leaderboard(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/tournaments/leaderboard", query: params.isEmpty ? nil : params)
    }

    public func tournamentLeaderboard(_ tournamentId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/tournaments/leaderboard_tournament", query: ["tournament_id": tournamentId])
    }

    public func join(_ tournamentId: String, data: [String: Any] = [:]) async throws -> Any? {
        var body = data
        body["tournament_id"] = tournamentId
        return try await transport.request(method: "POST", path: "/tournaments/join", body: body)
    }

    public func leave(_ tournamentId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/tournaments/leave", body: ["tournament_id": tournamentId])
    }
}
