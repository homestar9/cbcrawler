# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-12-01

### Added

- First release. The crawler was extracted from
  [sitemap-spider](https://github.com/homestar9/sitemap-generator) 1.x (now sitemap-generator) so any
  ColdBox application can crawl a website without generating a sitemap.
- `Crawler.crawl( urls, options, progress, onPage )` crawls a site and returns
  its pages, broken URLs, ignored URLs, and redirects.
- Per-crawl `options` struct that can override any module setting for one
  crawl, so several modules in the same application can crawl with different
  configurations.
- `onPage` callback that receives each page (including its HTML) as it is
  fetched.
- `collectPages : false` option that counts pages without storing them, for
  large crawls that process pages through `onPage`.
- `Crawler.discover( urls, options )` returns only the discovered page URLs.
- Two fetch backends behind the `IBrowser` interface: `Jsoup@cbcrawler`
  (fast, no JavaScript) and `Playwright@cbcrawler` (rendered pages, requires
  the optional `cbPlaywright` module).

### Changed (compared to the crawler inside sitemap-spider 1.x)

- Page structs no longer carry `priority` (a sitemap concept). They now carry
  `fetchedAt`, the date the crawler fetched the page, plus the existing
  `depth` value that consumers can turn into any score they want.
- `lastModified` is always an empty string when unknown. The old
  `lastModFallback = "crawlTime"` substitution now lives in sitemap-generator.
- Bundles jsoup 1.24.1.
- Requires cbjavaloader 2.7.0, which no longer shares one class loader across
  every application on the server.
- The default `notAllowedPattern` also skips `.avif`, `.ico`, `.bmp`, `.tif`,
  `.map`, font, audio, video, `.zip`, and `.gz` URLs, and it matches file
  URLs that end in a query string, such as `site.css?v=3`. These URLs go to
  the asset check instead of being fetched as pages. PDFs are still crawled.
