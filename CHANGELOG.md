# Changelog

All notable changes to this project will be documented in this file.

## Unreleased

### Added

* Support named and positional bind values through `QueryRequest#params`.
* `ColumnDescriptor` value objects (`Data`) for query columns, with `name` and `type` readers.
* `QueryLogResponse` exposes `threads`, `fingerprint`, `session_catalog`, and `session_schema`.
* `get_query` accepts `live:` to poll progress without searching the query history.

### Changed

* Align the pinned client spec with v0.14.0, including sessionless cancellation.
* `cancel_query` no longer requires `session_id:`; a supplied value is still sent for older servers.
* Require Ruby 3.2 or newer (`ColumnDescriptor` is a `Data` class). CI already only tested 3.2+.
* `query` streams its result: rows are parsed and yielded as `/query` chunks arrive, instead of after the whole body is held in memory. This works with the Faraday, HTTPX and Net::HTTP adapters.
* A malformed `/query` NDJSON line now raises `ParseError` instead of being skipped.

### Fixed

* HTTPX non-streaming requests now retain the configured base URL, including query-log and cancellation calls.
* `QueryLogResponse#progress` is no longer always `nil`.
* `query` works with the HTTPX adapter. It raised `HTTPX::Error: invalid URI: /query` because the streamed request lost the client's base URL.
* `QueryResult#columns` and `query_all[:columns]` return typed column descriptors again instead of bare names; rows stay keyed by column name.
* A malformed `/query` column line (anything other than an array of `{ "name", "type" }` string objects) now raises `ParseError` instead of passing through untyped.

## [0.11.0](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.10.2...altertable-lakehouse/v0.11.0) (2026-12-18)


### Features

* **query:** accept live: on get_query to poll without searching the query history ([#71](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/71)) ([e077edb](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/e077edb8cf3c41746bac1e80ae1064b3755d7556))

## [0.10.2](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.10.1...altertable-lakehouse/v0.10.2) (2026-12-11)


### Bug Fixes

* **query:** align management transport with spec v0.14.0 ([#69](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/69)) ([e3da140](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/e3da1406381efcd6c8dba5fb3cef5c8db3b7851a))

## [0.10.1](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.10.0...altertable-lakehouse/v0.10.1) (2026-12-07)


### Bug Fixes

* **deps:** remove vulnerable Ruby development dependencies ([#67](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/67)) ([25ceede](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/25ceedeeb955132e22adef5b833ce7c568dd570b))

## [0.10.0](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.9.1...altertable-lakehouse/v0.10.0) (2026-11-06)


### Features

* **query:** stream /query rows as chunks arrive ([#64](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/64)) ([493395e](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/493395e7577e766f24a42ba6f50d7c1b6d99957f))

## [0.9.1](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.9.0...altertable-lakehouse/v0.9.1) (2026-11-03)


### Bug Fixes

* **query:** read query log progress from top-level fields ([#60](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/60)) ([d73f6e2](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/d73f6e2041d05fff2cdfa793da42f2ff67b8e413))

## [0.9.0](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.8.2...altertable-lakehouse/v0.9.0) (2026-10-12)


### Miscellaneous Chores

* release 0.9.0 ([#58](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/58)) ([55fff71](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/55fff719c9e988d07cedd1a820752001aa4b53ea))

## [0.8.2](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.8.1...altertable-lakehouse/v0.8.2) (2026-10-12)


### Bug Fixes

* **query:** restore typed column descriptors ([a16ea67](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/a16ea679f581bcedf665f1f7b487601b34f66432))

## [0.8.1](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.8.0...altertable-lakehouse/v0.8.1) (2026-10-07)


### Bug Fixes

* **error:** implement proper query error parsing ([#54](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/54)) ([86f6512](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/86f6512cfc6c58822981d0ac4824b7479dd1f2f4))

## [0.8.0](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.7.0...altertable-lakehouse/v0.8.0) (2026-10-07)


### Features

* **query:** support bind parameters ([#52](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/52)) ([33b2fb3](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/33b2fb38d82714a344263e1d77e4552e152b9aaa))

## [0.7.0](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.6.0...altertable-lakehouse/v0.7.0) (2026-08-26)


### Features

* pass proxy through as a raw options override ([#50](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/50)) ([f2af534](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/f2af53452b42b8421f6529d532e23546ffe80c16))

## [0.6.0](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.5.1...altertable-lakehouse/v0.6.0) (2026-06-30)


### Features

* add configurable open timeout ([#41](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/41)) ([f568a96](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/f568a96a4fcc59dd91a622c6119779e1e9171bda))


### Bug Fixes

* **api:** expose upsert API ([#42](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/42)) ([fcda808](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/fcda808db2c52a526d848f56fa3509bdb2738310))

## [0.5.1](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.5.0...altertable-lakehouse/v0.5.1) (2026-05-29)


### Bug Fixes

* **array payload:** ensure array payload are also converted to JSON ([#39](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/39)) ([0d01361](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/0d013615f44104890f482c20da9316b9f8a7fee4))

## [0.5.0](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.4.2...altertable-lakehouse/v0.5.0) (2026-05-28)


### Features

* add optional headers to all methods ([#37](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/37)) ([34e3c2d](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/34e3c2d943742a5f2a3f6a309154a8ee9aa84dc7))

## [0.4.2](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.4.1...altertable-lakehouse/v0.4.2) (2026-05-27)


### Bug Fixes

* **rbi:** fix more RBI signatures ([#35](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/35)) ([8be797c](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/8be797c813a9295795c1aedd9bc1c1d186b1e4cc))

## [0.4.1](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.4.0...altertable-lakehouse/v0.4.1) (2026-05-27)


### Bug Fixes

* **rbi:** rework RBI syntax & nested types ([#33](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/33)) ([4845ab1](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/4845ab1dbb1bfbac04eb4629b0f81ce0e4422e0d))

## [0.4.0](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse/v0.3.0...altertable-lakehouse/v0.4.0) (2026-05-27)


### Features

* add v0.11.0 lakehouse operations ([#27](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/27)) ([cc52dbb](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/cc52dbb4ef995b027697f6fa68164f6704e02058))
* **explain:** add /explain support ([#31](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/31)) ([b326e94](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/b326e949742f9f4c89e5ea2aeb67028513e8a118))
* **typings:** add RBI & RBS typings ([#29](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/29)) ([c569e6d](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/c569e6d58c1c36af2f51a329591eebd2e0677d17))

## [0.3.0](https://github.com/altertable-ai/altertable-lakehouse-ruby/compare/altertable-lakehouse-v0.2.0...altertable-lakehouse/v0.3.0) (2026-03-08)


### Features

* bootstrap initial SDK based on specs v0.1.0 ([#2](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/2)) ([7bfca30](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/7bfca30d2f1db4d1892eb75f819343c9922962c7))
* optional http client (faraday/httpx/net-http) with adapter pattern ([#15](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/15)) ([8189d9f](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/8189d9f5313d1728ece0ec58f09c74d9e0e61e5a))
* update SDK to specs v0.3.0 ([#5](https://github.com/altertable-ai/altertable-lakehouse-ruby/issues/5)) ([23e3a55](https://github.com/altertable-ai/altertable-lakehouse-ruby/commit/23e3a5507347c66616f995710392de3e2690eb78))

## [Unreleased]

### Documentation

- Align the pinned spec with v0.15.0 and document `4XL` deprecation: the server runs it as `3XL` (128 threads). Preserve existing wire compatibility.

### Changed
- **BREAKING**: Removed per-request credential overrides from all client methods to comply with v0.3.0 specs. Authentication must now be configured at initialization time.

## [0.2.0] - 2026-03-04

### Changed
- **BREAKING**: Replaced Bearer token authentication with HTTP Basic Auth.
- **BREAKING**: Removed `api_key` argument from `Altertable::Lakehouse::Client.new`.
- Added support for `username`/`password` and `basic_auth_token` in client initialization.
- Added environment variable support for `ALTERTABLE_USERNAME`, `ALTERTABLE_PASSWORD`, and `ALTERTABLE_BASIC_AUTH_TOKEN`.
- Updated streaming query parsing to raise `ParseError` on malformed JSON lines instead of silently ignoring them.

## [0.1.0] - 2026-03-04

### Added
- Initial implementation of Altertable Lakehouse Ruby Client.
- Support for `append`, `query` (streamed/accumulated), `upsert`, `validate`.
- Support for `get_query`, `cancel_query`.
- Typed request/response models.
- Faraday-based HTTP client with retries.
