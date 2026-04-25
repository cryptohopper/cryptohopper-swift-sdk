import XCTest
@testable import Cryptohopper

/// Spot-checks path + body wiring for at least one method on every resource.
final class ResourcesTests: XCTestCase {
    private var client: Client!
    private var mock: MockHTTPClient!

    override func setUpWithError() throws {
        mock = MockHTTPClient()
        for _ in 0..<40 { mock.enqueue(body: "{\"data\":[]}") }
        client = try Client(apiKey: "test-token", httpClient: mock)
    }

    private func assertPathEnds(with suffix: String) {
        XCTAssertTrue(mock.lastRequest!.url!.path.hasSuffix(suffix),
                      "expected path ending '\(suffix)', got '\(mock.lastRequest!.url!.path)'")
    }

    func testHoppersListPath() async throws {
        _ = try await client.hoppers.list()
        assertPathEnds(with: "/hopper/list")
    }

    func testHoppersConfigUpdateMergesHopperId() async throws {
        _ = try await client.hoppers.configUpdate("42", ["dca": true])
        let body = mock.bodyJSON(of: mock.lastRequest!)!
        XCTAssertEqual(body["hopper_id"] as? String, "42")
        XCTAssertEqual(body["dca"] as? Bool, true)
    }

    func testExchangeForexRatesHyphenatedPath() async throws {
        _ = try await client.exchange.forexRates()
        assertPathEnds(with: "/exchange/forex-rates")
    }

    func testStrategyListHitsStrategiesPlural() async throws {
        _ = try await client.strategy.list()
        assertPathEnds(with: "/strategy/strategies")
    }

    func testBacktestCreateHitsNew() async throws {
        _ = try await client.backtest.create(["foo": "bar"])
        assertPathEnds(with: "/backtest/new")
    }

    func testMarketItemsHitsMarketitemsPath() async throws {
        _ = try await client.market.items()
        assertPathEnds(with: "/market/marketitems")
    }

    func testSignalsChartDataPath() async throws {
        _ = try await client.signals.chartData()
        assertPathEnds(with: "/signals/chartdata")
    }

    func testArbitrageMarketCancelHyphenated() async throws {
        _ = try await client.arbitrage.marketCancel()
        assertPathEnds(with: "/arbitrage/market-cancel")
    }

    func testArbitrageDeleteBacklogPostsId() async throws {
        _ = try await client.arbitrage.deleteBacklog("bl-1")
        let body = mock.bodyJSON(of: mock.lastRequest!)!
        XCTAssertEqual(body["backlog_id"] as? String, "bl-1")
    }

    func testMarketMakerSetMarketTrendHyphenated() async throws {
        _ = try await client.marketmaker.setMarketTrend(["trend": "up"])
        assertPathEnds(with: "/marketmaker/set-market-trend")
    }

    func testTemplateLoadSendsBothIds() async throws {
        _ = try await client.template.load(templateId: "7", hopperId: "99")
        let body = mock.bodyJSON(of: mock.lastRequest!)!
        XCTAssertEqual(body["template_id"] as? String, "7")
        XCTAssertEqual(body["hopper_id"] as? String, "99")
    }

    func testAILlmAnalyzePath() async throws {
        _ = try await client.ai.llmAnalyze(["model": "gpt-5"])
        assertPathEnds(with: "/ai/doaillmanalyze")
    }

    func testAIGetCreditsKeepsServerPrefix() async throws {
        _ = try await client.ai.getCredits()
        assertPathEnds(with: "/ai/getaicredits")
    }

    func testPlatformSearchDocumentationPassesQ() async throws {
        _ = try await client.platform.searchDocumentation("dca")
        let q = mock.lastRequest!.url!.query!
        XCTAssertTrue(q.contains("q=dca"))
    }

    func testChartShareSaveHyphenated() async throws {
        _ = try await client.chart.shareSave(["foo": 1])
        assertPathEnds(with: "/chart/share-save")
    }

    func testSubscriptionStopSubscriptionEmptyBody() async throws {
        _ = try await client.subscription.stopSubscription()
        let req = mock.lastRequest!
        XCTAssertEqual(req.httpMethod, "POST")
        let body = mock.bodyJSON(of: req)
        XCTAssertEqual(body?.count ?? 0, 0)
    }

    func testSocialGetConversationMapsToLoadconversation() async throws {
        _ = try await client.social.getConversation("c-42")
        assertPathEnds(with: "/social/loadconversation")
    }

    func testSocialCreatePostMapsToBarePost() async throws {
        _ = try await client.social.createPost(["text": "hi"])
        assertPathEnds(with: "/social/post")
    }

    func testTournamentsListHitsGettournaments() async throws {
        _ = try await client.tournaments.list()
        assertPathEnds(with: "/tournaments/gettournaments")
    }

    func testTournamentsTournamentLeaderboardUnderscored() async throws {
        _ = try await client.tournaments.tournamentLeaderboard("9")
        assertPathEnds(with: "/tournaments/leaderboard_tournament")
    }

    func testUserGetHitsUserGet() async throws {
        _ = try await client.user.get()
        assertPathEnds(with: "/user/get")
    }

    func testWebhooksCreatePostsToApiWebhookCreate() async throws {
        _ = try await client.webhooks.create(["url": "https://example.com/hook"])
        assertPathEnds(with: "/api/webhook_create")
    }

    func testAppInAppPurchaseUnderscored() async throws {
        _ = try await client.app.inAppPurchase(["receipt": "abc"])
        assertPathEnds(with: "/app/in_app_purchase")
    }

    func testTemplateSaveHyphenated() async throws {
        _ = try await client.template.save(["foo": 1])
        assertPathEnds(with: "/template/save-template")
    }

    func testStrategyUpdateHitsEdit() async throws {
        _ = try await client.strategy.update("3", ["name": "foo"])
        assertPathEnds(with: "/strategy/edit")
    }
}
