import Foundation

/// Asynchronous Cryptohopper API client.
///
/// ```swift
/// import Cryptohopper
///
/// let client = try Client(apiKey: ProcessInfo.processInfo.environment["CRYPTOHOPPER_TOKEN"]!)
/// let me = try await client.user.get()
/// let ticker = try await client.exchange.ticker(exchange: "binance", market: "BTC/USDT")
/// ```
public struct Client {
    public let transport: Transport

    public let user: UserResource
    public let hoppers: HoppersResource
    public let exchange: ExchangeResource
    public let strategy: StrategyResource
    public let backtest: BacktestResource
    public let market: MarketResource
    public let signals: SignalsResource
    public let arbitrage: ArbitrageResource
    public let marketmaker: MarketMakerResource
    public let template: TemplateResource
    public let ai: AIResource
    public let platform: PlatformResource
    public let chart: ChartResource
    public let subscription: SubscriptionResource
    public let social: SocialResource
    public let tournaments: TournamentsResource
    public let webhooks: WebhooksResource
    public let app: AppResource

    /// Build a Cryptohopper client.
    ///
    /// - Parameters:
    ///   - apiKey: 40-char OAuth2 bearer token.
    ///   - appKey: Optional OAuth `client_id`, sent as `x-api-app-key` so the
    ///     server can attribute traffic and apply per-app rate limits.
    ///   - baseURL: Override for staging or a local dev server. Defaults to
    ///     `https://api.cryptohopper.com/v1`.
    ///   - timeout: Per-request timeout, in seconds. Defaults to 30.
    ///   - maxRetries: Retries on HTTP 429 honouring `Retry-After`. Pass `0`
    ///     to disable. Defaults to 3.
    ///   - userAgent: Appended after `cryptohopper-sdk-swift/<version>`.
    ///   - httpClient: Bring-your-own `HTTPClient` (mainly for tests).
    public init(
        apiKey: String,
        appKey: String? = nil,
        baseURL: String? = nil,
        timeout: TimeInterval = Transport.defaultTimeout,
        maxRetries: Int = Transport.defaultMaxRetries,
        userAgent: String? = nil,
        httpClient: HTTPClient? = nil
    ) throws {
        guard !apiKey.isEmpty else {
            throw CryptohopperError(
                code: .validationError,
                message: "apiKey must not be empty",
                status: 0
            )
        }
        let transport = Transport(
            apiKey: apiKey,
            appKey: appKey,
            baseURL: baseURL,
            timeout: timeout,
            maxRetries: maxRetries,
            userAgent: userAgent,
            httpClient: httpClient
        )
        self.transport = transport
        self.user = UserResource(transport: transport)
        self.hoppers = HoppersResource(transport: transport)
        self.exchange = ExchangeResource(transport: transport)
        self.strategy = StrategyResource(transport: transport)
        self.backtest = BacktestResource(transport: transport)
        self.market = MarketResource(transport: transport)
        self.signals = SignalsResource(transport: transport)
        self.arbitrage = ArbitrageResource(transport: transport)
        self.marketmaker = MarketMakerResource(transport: transport)
        self.template = TemplateResource(transport: transport)
        self.ai = AIResource(transport: transport)
        self.platform = PlatformResource(transport: transport)
        self.chart = ChartResource(transport: transport)
        self.subscription = SubscriptionResource(transport: transport)
        self.social = SocialResource(transport: transport)
        self.tournaments = TournamentsResource(transport: transport)
        self.webhooks = WebhooksResource(transport: transport)
        self.app = AppResource(transport: transport)
    }
}
