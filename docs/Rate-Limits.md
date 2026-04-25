# Rate Limits

Cryptohopper applies per-bucket rate limits on the server. When you hit one, you get a `429` with a `Retry-After` header. The SDK handles this for you.

## The default behaviour

On every `429`, the SDK:

1. Parses `Retry-After` (either seconds-as-integer or HTTP-date form) into milliseconds.
2. Sleeps that long via `Task.sleep` (falling back to exponential back-off if the header is missing).
3. Retries the request.
4. Repeats up to `maxRetries:` (default 3).

If retries exhaust, the call throws `CryptohopperError` with `code == .rateLimited` and `retryAfterMs` set to the last seen retry hint.

## Configuring it

```swift
let client = try Client(
    apiKey:     token,
    maxRetries: 10,
    timeout:    60                               // bump if 10 retries push past 30s total
)
```

To **disable** retries entirely (e.g. you want to do your own back-off):

```swift
let client = try Client(apiKey: token, maxRetries: 0)
```

With `maxRetries: 0`, a 429 throws immediately as `.rateLimited`. Inspect `error.retryAfterMs` and schedule the retry on your own timeline.

## Buckets

Cryptohopper has three named buckets:

| Bucket | Scope | Example endpoints |
|---|---|---|
| `normal` | Most reads + writes | `/user/get`, `/hopper/list`, `/hopper/update`, `/exchange/ticker` |
| `order` | Anything that places or modifies orders | `/hopper/buy`, `/hopper/sell`, `/hopper/panic` |
| `backtest` | The (expensive) backtest subsystem | `/backtest/new`, `/backtest/get` |

The SDK doesn't know which bucket a call hits — it only sees the 429. You don't need to either; the server tells you when you're limited.

## Backfill jobs (own back-off)

If you're ingesting historical data and need to fetch many pages, take ownership of the back-off:

```swift
let client = try Client(apiKey: token, maxRetries: 0)

for hopperId in allHopperIds {
    while true {
        do {
            let orders = try await client.hoppers.orders(hopperId)
            try await process(orders)
            break
        } catch let error as CryptohopperError where error.code == .rateLimited {
            let waitMs = error.retryAfterMs ?? 1000
            try await Task.sleep(for: .milliseconds(waitMs))
        }
    }
}
```

This pattern lets a long-running job honour rate limits without stalling other work, because you decide the pacing.

## Capping concurrency

`withThrowingTaskGroup` runs everything in parallel — perfect for quick fan-out, but trips rate limits at scale. To bound concurrency, add tasks in waves:

```swift
let maxConcurrent = 4

let results = try await withThrowingTaskGroup(of: (String, Any?).self) { group in
    var inFlight = 0
    var iterator = hopperIds.makeIterator()

    // Prime the group with `maxConcurrent` tasks.
    while inFlight < maxConcurrent, let id = iterator.next() {
        group.addTask { (id, try await client.hoppers.get(id)) }
        inFlight += 1
    }

    var out: [String: Any?] = [:]
    while let (id, hopper) = try await group.next() {
        out[id] = hopper
        inFlight -= 1

        // Fire one more task per completed task — keeps `maxConcurrent` running.
        if let next = iterator.next() {
            group.addTask { (next, try await client.hoppers.get(next)) }
            inFlight += 1
        }
    }
    return out
}
```

Empirically, **4–8 concurrent workers** is comfortable for most accounts. Higher is feasible with `appKey:` set (which gives your OAuth app its own quota) but plan to back off explicitly.

For more elaborate scheduling, `swift-async-algorithms` has primitives like `AsyncStream` + `chunked` that compose well with the SDK.

## SwiftUI / async UI integration

In SwiftUI, the SDK's automatic 429 retry just works inside `.task { await load() }` modifiers — `Task.sleep` correctly yields to the runtime and SwiftUI's view-update loop. Your spinner stays visible while the SDK is back-off-sleeping.

If you want explicit control over the retry UI:

```swift
@Observable
final class TickerVM {
    var ticker: [String: Any]?
    var rateLimitedRetryIn: Duration?  // shown as a countdown

    let client: Client

    func load() async {
        do {
            ticker = try await client.exchange.ticker(
                exchange: "binance",
                market: "BTC/USDT"
            ) as? [String: Any]
        } catch let error as CryptohopperError where error.code == .rateLimited {
            rateLimitedRetryIn = .milliseconds(error.retryAfterMs ?? 5000)
        } catch { /* ... */ }
    }
}
```

## What the SDK does NOT do

- **No global semaphore.** If you spawn many parallel requests via `withThrowingTaskGroup`, every retry is independent — you might get many simultaneous `Task.sleep` calls. Cap concurrency yourself (see above).
- **No adaptive slow-down.** After a 429, the SDK waits and retries that one call. It doesn't throttle future calls.
- **No client-side bucket tracking.** The server is the source of truth.

## Diagnosing "always rate-limited"

If every request throws `.rateLimited` even at low volume:

1. Check that your app hasn't been flagged for abuse in the Cryptohopper dashboard.
2. Confirm your retry logic doesn't accidentally retry on non-429 errors too — `error.code == .rateLimited` is the canonical guard.
3. Inspect `error.serverCode` — Cryptohopper sometimes includes a numeric detail there that clarifies which bucket you've tripped.
4. Mobile apps sharing one OAuth app's token quota across thousands of users will trip limits constantly. Issue a per-user OAuth flow (each user gets their own token from `/oauth2/authorize`), or build a server-side proxy that fans out user requests with proper throttling.

## Background tasks

iOS / macOS apps that go to background during a long retry chain risk system-killed URLSession requests. The SDK surfaces system termination as `CryptohopperError(code: .networkError)`. To survive:

- For iOS, schedule a `BGTaskScheduler` task and resume there.
- For macOS, the app process typically stays alive — fewer caveats.
- For server-side Swift (Vapor, Hummingbird), the SDK behaves like any other long-running async work.

## Combining with `Task.timeout`

A subtle interaction: if you wrap an SDK call in `Task` with a deadline, and a 429 retry's `Task.sleep` happens to be running when the deadline expires, the sleep is cancelled cleanly via `CancellationError`. The SDK's retry loop sees the cancellation and propagates it — the call throws `CancellationError`, not `CryptohopperError`. Handle both:

```swift
do {
    let result = try await Task {
        try await Task.sleep(for: .seconds(5))  // your deadline
        try Task.checkCancellation()
        return try await client.hoppers.list()
    }.value
} catch is CancellationError {
    // user cancelled or deadline hit
} catch let error as CryptohopperError {
    // SDK error — handle by code
}
```

This composes cleanly with SwiftUI's `.task(id:)` modifier which auto-cancels in-flight tasks when the `id` changes.
