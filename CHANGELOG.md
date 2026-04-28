# Changelog

All notable changes to `cryptohopper-swift-sdk` are documented here. The format
follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the
project adheres to [Semantic Versioning](https://semver.org/).

## 0.1.0-alpha.2 — Unreleased

### Fixed
- **Critical: every authenticated request was rejected by the API gateway.** The transport sent `Authorization: Bearer <token>`, which the AWS API Gateway in front of `api.cryptohopper.com/v1/*` rejects (`405 Missing Authentication Token`). Cryptohopper's Public API v1 uses `access-token: <token>` — confirmed by the official [API documentation](https://www.cryptohopper.com/api-documentation/how-the-api-works) and the legacy `cryptohopper-ios-sdk` (which sends `access-token` for v1 calls; only the V2 admin API uses `Authorization: Bearer`). Switching to send `access-token`. The `Authorization` header is no longer set.

### Compatibility
No public-API change. `client.user.get()`, `client.hoppers.list()`, etc. keep their signatures.

## 0.1.0-alpha.1 — 2026-04-25

Initial alpha release. Full coverage of all 18 public API domains from day one.

### Added

- `Cryptohopper.Client` — async client built on `URLSession` (or any `HTTPClient` you bring) with typed errors, auto-retry on HTTP 429, and async/await throughout.
- `Cryptohopper.CryptohopperError` — single error type whose `code` follows the shared SDK taxonomy (`UNAUTHORIZED`, `FORBIDDEN`, `NOT_FOUND`, `RATE_LIMITED`, `VALIDATION_ERROR`, `DEVICE_UNAUTHORIZED`, `CONFLICT`, `SERVER_ERROR`, `SERVICE_UNAVAILABLE`, `NETWORK_ERROR`, `TIMEOUT`, `UNKNOWN`) plus a `.other(String)` variant for forward-compatibility with new server-side codes.
- Auto-retry on HTTP 429 honouring `Retry-After`; default `maxRetries: 3`, disableable via `maxRetries: 0`.
- Resource types: `user`, `hoppers`, `exchange`, `strategy`, `backtest`, `market`, `signals`, `arbitrage`, `marketmaker`, `template`, `ai`, `platform`, `chart`, `subscription`, `social`, `tournaments`, `webhooks`, `app`.
- XCTest suite covering client construction, error mapping, retry behaviour, and resource path/body wiring across all 18 domains.
- Platforms: iOS 13+, macOS 10.15+, tvOS 13+, watchOS 6+. Linux supported via `FoundationNetworking`.
