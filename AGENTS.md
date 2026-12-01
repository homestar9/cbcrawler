# cbcrawler - AI Agent Instructions

**cbcrawler** is a ColdBox module that crawls websites and returns their pages,
links, and failures. It is the crawler that was extracted from the
`sitemap-generator` module (formerly sitemap-spider) so other applications (sitemap generators,
accessibility scanners, link checkers) can reuse it.

This document provides an overview of the project structure, conventions, and
dependencies for agents working on this codebase. Keep it up to date when your
changes affect the information here.

## Stack

- **Language:** CFML (ColdFusion Markup Language)
- **Framework:** ColdBox 8.x (MVC, Dependency Injection via WireBox)
- **Engines:** Adobe ColdFusion 2023+, Lucee 5, 6, and Boxlang 1 (CFML compat)
- **Test Framework:** TestBox 7.x (BDD-style specs)
- **Package Manager:** CommandBox (ForgeBox dependencies in `box.json`)
- **Port:** 61003 (configured in each `server-*.json`)

## Core Application Structure

All application code lives in `models/`. A crawl runs through this call flow:

`Crawler.crawl()` (breadth-first queue) →
`models/browsers/Jsoup.fetchUrl()` (jsoup loaded via cbjavaloader) → `Parser`
(extracts links, canonical URL, last-modified, nofollow) → the crawl result
struct `{ pages, badUrls, processedUrls, ignored, redirects, assetsChecked,
runAsync }`.

Key design points:

- **Per-crawl options.** `crawl( urls, options, progress, onPage )` merges the
  `options` struct over a `duplicate()` of the module settings, so one crawl's
  configuration never leaks into another. `excludeUrls` and `collectPages` are
  crawl inputs, not settings. Unknown option keys log a warning.
- **Settings push-down.** `Parser` and the browsers inject the module settings
  as defaults, but `Crawler` pushes its merged per-crawl settings into them
  (`parser.setSettings()`, `applyBrowserSettings()`), so per-crawl overrides
  reach every collaborator. Custom browsers without a `setSettings()` method
  still work; the push is guarded.
- **onPage callback.** Fires once per unique page after parsing and before the
  noindex filter, with a payload that includes the page HTML. With `runAsync`
  it runs on worker threads, so consumers must be thread-safe. Callback errors
  are logged and the crawl continues.
- **collectPages : false** counts pages (for maxPages) without storing them.
- The browser backend is selected by the `browserDsl` module setting
  (default `Jsoup@cbcrawler`). Implementations live in `models/browsers/` and
  share the `IBrowser` interface. `Playwright@cbcrawler` needs the optional
  cbPlaywright module and is not parallel-safe.

Two contract details consumers depend on:

- `fetchUrl()` throws `StatusCodeException` with `errorCode` set to the HTTP
  status and `extendedInfo` set to JSON holding `status`, `url`, and `chain`.
  `Crawler.classifyFetchError()` reads them and degrades to `status: 0` /
  `reason: "unknown"` when a backend omits them.
- `checkUrl()` never throws. It returns
  `{ ok, status, url, redirectChain, error }` for every URL.

## Key Dependencies and Modules

- **Runtime:** `cbjavaloader` is the only runtime dependency (`box.json`,
  `ModuleConfig.cfc`). Its `onLoad()` loads the jsoup jar from `lib/` so the
  Jsoup browser can fetch and parse HTML. It is pinned to `2.7.0`, the first
  version that stops sharing one class loader across every app on the server
  (that bug made jars go missing).
- **jsoup:** the jar lives in `lib/` (currently 1.24.1). To upgrade, swap the
  jar; `onLoad()` loads every jar in that folder.
- **Known consumer:** `sitemap-generator` 2.x depends on this module. Its
  `SitemapService` passes its own settings through as per-crawl options and
  adds sitemap-only concepts (priority, lastModFallback) on top of the crawl
  result. Do not reintroduce sitemap concepts here.

## Project-Specific Conventions

### Code Style

- **Dependency injection:** Use `property name="service" inject` over manual getInstance()
- **Naming:** PascalCase for components, camelCase for methods/variables.
- **Logging:** LogBox logger injected via `property name="logger" inject="logbox:logger:{this}"`. Use `logger.error()` for failures.
- **Member Functions** Use CFML member functions, when available, over passing variables into the function. Example: prefer `myArray.append(value)` over `arrayAppend(myArray, value)`. The only exception is when writing tests and using loops/each. In those cases, prefer `for` loops for better stack traces.
- **CFML Structs** When checking for key existence, use the member function `keyExists()` instead of `structKeyExists()` always.
- **Method Comments:** Every method in a component (public and private) should have a docblock comment above it describing its purpose and any non-obvious behavior. Keep them concise.
- **Do not run cfformat** - The user will run it manually when needed.

### Gotchas to watch out for

- **DI Availability:** When injecting a property with `inject="..."`, the
  property is not available in the `init()` method. Use `onDiComplete()` for
  setup that needs injected dependencies.
- **Thread safety:** `Crawler` swaps its state containers for
  `java.util.concurrent` types when `runAsync` is on (`initAsyncState()`).
  Any new crawl state must follow the same pattern.

## Testing

```bash
# Start the server (Lucee 6 shown; see box.json scripts for other engines)
box server start serverConfigFile=server-lucee@6.json

# Run all tests via browser
http://localhost:61003/tests/runner.cfm

# Run tests from the CLI using the `box testbox run` command.
box testbox run runner="http://localhost:61003/tests/runner.cfm" bundles="tests.specs.CrawlerSpec" verbose=false
```

## Releasing

Releases use [commandbox-release](https://github.com/homestar9/commandbox-release).
Settings live in `release.json` (branch, engines, test runner, publish targets).
Add notes under `## [Unreleased]` in `CHANGELOG.md`, then run
`box release publish <level> --dryRun` followed by `box release publish <level>`.
`ModuleConfig.cfc` reads `this.version` from `box.json`, so there are no
version tokens to replace.

Spec map:

- `CrawlerSpec` — crawl behavior with a fake browser (no HTTP), including the
  options merge, onPage, collectPages, and discover().
- `CrawlIntegrationSpec` — live HTTP crawl of `tests/resources/sample-site`.
- `ParserSpec`, `RobotsParserSpec`, `CrawlProgressSpec` — unit specs.
- `PlaywrightSpec` — real Playwright crawls; skips when the driver is missing.
