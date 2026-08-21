# cbcrawler

A reusable website crawler for ColdBox applications. Point it at a URL and it
crawls the site breadth-first, honoring robots.txt, and returns the pages it
found along with broken URLs, redirects, and skipped URLs.

cbcrawler started life as the crawler inside
[sitemap-spider](https://github.com/homestar9/sitemap-spider). It was extracted
so any module can crawl a site — a sitemap generator, an accessibility scanner,
a broken-link checker — each with its own configuration.

## Requirements

- ColdBox 8.x
- Adobe ColdFusion 2023+, Lucee 5/6, or BoxLang 1 (CFML compatibility mode)

## Installation

```bash
box install cbcrawler
```

The module bundles [jsoup](https://jsoup.org/) for HTML fetching and parsing
and loads it through `cbjavaloader` (installed automatically).

## Quick start

```cfc
var crawler = getInstance( "Crawler@cbcrawler" );

var result = crawler.crawl( "https://example.com/" );

// result.pages         : array of { url, lastModified, fetchedAt, depth, images, alternates, videos }
// result.badUrls       : struct of failed URLs -> { message, status, reason, kind, redirectChain, foundOn }
// result.redirects     : array of { from, to, status, chain, foundOn }
// result.ignored       : array of { url, reason } for skipped URLs
// result.processedUrls : every URL the crawler claimed
```

Only want the URLs?

```cfc
var urls = crawler.discover( "https://example.com/" );
```

## Per-crawl options

Every module setting can be overridden for a single crawl through the
`options` argument. The crawler works on a private copy of the settings, so
several modules in one application can crawl at the same time with different
configurations and never affect each other.

```cfc
var result = crawler.crawl(
    urls    = "https://example.com/",
    options = {
        maxDepth   : 3,
        maxPages   : 200,
        runAsync   : true,           // parallel workers
        browserDsl : "Jsoup@cbcrawler"
    }
);
```

Two option keys are crawl inputs rather than settings:

- `excludeUrls` (array, default `[]`): exact URLs to skip.
- `collectPages` (boolean, default `true`): `false` leaves `result.pages`
  empty so a large crawl processed through `onPage` does not hold every page
  in memory.

Unknown option keys log a warning and are ignored.

## The onPage callback

Pass a closure as `onPage` to process each page as it is fetched. The payload
includes fields that `result.pages` does not keep — most importantly the
page's HTML — so you can work with the full page without the crawler storing
it.

```cfc
var findings = createObject( "java", "java.util.concurrent.ConcurrentLinkedQueue" ).init();

var result = crawler.crawl(
    urls    = "https://example.com/",
    options = {
        browserDsl   : "Playwright@cbcrawler", // rendered DOM
        collectPages : false,                  // stream, do not accumulate
        maxPages     : 500
    },
    onPage  = function( page, progress ){
        // page: { url, requestedUrl, depth, fetchedAt, lastModified, noIndex,
        //         contentType, headers, html (HTML responses only), links,
        //         images, alternates, videos }
        findings.add( myService.inspect( page.url, page.html ) );
        if ( findings.size() >= 1000 ) {
            progress.cancel(); // stop the crawl early
        }
    }
);
```

Rules for the callback:

- It fires once per unique page, after parsing and **before** the noindex
  filter, so noindex pages are announced too (check `page.noIndex`).
- With `runAsync : true` it runs on several worker threads at once. Use
  thread-safe accumulation (like the Java queue above) or crawl with
  `runAsync : false`.
- An error thrown inside the callback is logged and the crawl continues.

## Progress and cancellation

Pass a `CrawlProgress@cbcrawler` instance to watch a crawl from another thread
or to cancel it:

```cfc
var progress = getInstance( "CrawlProgress@cbcrawler" );
// hand `progress` to crawl() on a background thread, then from anywhere:
progress.snapshot(); // { status, pagesFound, urlsProcessed, badUrls, remaining, canceled, elapsedMs }
progress.cancel();   // the current fetch finishes, then the crawl stops
```

## Browsers

Fetching goes through the `IBrowser` interface. Two backends ship with the
module:

- `Jsoup@cbcrawler` (default): plain HTTP requests plus HTML parsing. Fast,
  cheap, parallel-safe. No JavaScript.
- `Playwright@cbcrawler`: a real headless Chromium browser that runs
  JavaScript, for sites that render content or links client-side. Requires
  the optional [cbPlaywright](https://forgebox.io/view/cbPlaywright) module
  and its driver. Single-threaded (`runAsync` is ignored).

Select a backend with the `browserDsl` setting or per crawl through
`options.browserDsl`. You can write your own backend by implementing
`cbcrawler.models.browsers.IBrowser` and pointing `browserDsl` at it. The
contract details are documented in that interface, including the
`StatusCodeException` shape the crawler reads failure details from.

## Asset checking

Turn on `checkAssets` to verify every unique on-host asset (images, scripts,
documents) with a lightweight request after the page crawl. Broken assets are
reported in `result.badUrls` with `kind : "asset"`. Assets never become pages.

## Module settings

```cfc
moduleSettings = {
    cbcrawler : {
        browserDsl        : "Jsoup@cbcrawler",
        maxDepth          : 10,
        maxPages          : 1000,
        runAsync          : false,
        asyncMaxThreads   : 10,
        respectRobotsTxt  : true,
        respectNoIndex    : true,
        userAgent         : "cbcrawler",
        maxCrawlDelay     : 10,      // caps robots.txt Crawl-delay (seconds)
        notAllowedPattern : "\.(png|webp|svg|gif|js|css|jpg|jpeg)$|javascript:|mailto:|tel:",
        excludePattern    : "",      // regex; matches are skipped as "excluded"
        sessionParams     : "cfid,cftoken,jsessionid,utm_source,utm_medium,utm_campaign,utm_term,utm_content,fbclid,gclid",
        trackInboundLinks : true,    // remember which pages link to failing URLs
        maxInboundLinks   : 10,
        checkAssets       : false,
        maxAssetChecks    : 5000,
        includeImages     : false,   // collect page images
        includeHreflang   : false,   // collect alternate-language links
        includeVideos     : false,   // collect video metadata
        requestTimeout    : 10000,   // ms
        maxBodySize       : 5242880, // bytes (Jsoup)
        maxRedirects      : 20,      // Jsoup; Playwright manages its own
        waitStrategy      : "networkidle", // Playwright
        waitMs            : 0,             // Playwright
        waitForSelector   : ""             // Playwright
    }
};
```

These are application-wide defaults. Anything a consumer passes in `options`
wins for that one crawl.

## Testing

```bash
# Start the test harness (Lucee 6 shown; see box.json scripts for other engines)
box server start serverConfigFile=server-lucee@6.json

# Run a spec from the CLI
box testbox run runner="http://localhost:61003/tests/runner.cfm" bundles="tests.specs.CrawlerSpec" verbose=false
```

## License

MIT. See [LICENSE.md](LICENSE.md).
