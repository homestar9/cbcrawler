/**
 * Copyright Since 2005 ColdBox Framework by Luis Majano and Ortus Solutions, Corp
 * www.ortussolutions.com
 * ---
 */
component {

	// Module metadata
	this.title 				= "cbcrawler";
	this.author 			= "Angry Sam Productions";
	this.webURL 			= "https://www.angrysam.com";
	this.description 		= "A ColdBox module that crawls websites and returns their pages, links, and failures.";
	this.version 			= "@build.version@+@build.number@";

	// WireBox model namespace
	this.modelNamespace		= "cbcrawler";

	// CFML mapping
	this.cfmapping			= "cbcrawler";

	// Required ColdBox modules
	this.dependencies 		= [ "cbjavaloader" ];

	/**
	 * configure
	 *
	 * Defines the module settings and their default values.
	 *
	 * Every setting here is an application-wide default. Crawler.crawl() accepts
	 * an options struct that can override any of these values for one crawl, so
	 * several modules in the same application can each crawl with their own
	 * configuration.
	 */
	function configure(){
        // Module settings
		variables.settings = {
            libPath : modulePath & "/lib",
            browserDsl : "Jsoup@cbcrawler",
            maxDepth : 10,
            maxPages : 1000,
            // Enables parallel crawling when the browser supports it.
            runAsync : false,
            asyncMaxThreads : 10, // Number of workers in a parallel crawl.
            respectRobotsTxt : true, // Honors robots.txt Allow and Disallow rules.
            // Omits pages marked noindex but continues to follow their links.
            respectNoIndex : true,
            userAgent : "cbcrawler", // Sent with requests and matched in robots.txt.
            maxCrawlDelay : 10, // Maximum robots.txt Crawl-delay in seconds.
            notAllowedPattern : "\.(png|webp|svg|gif|js|css|jpg|jpeg)$|javascript:|mailto:|tel:",
            // Case-insensitive regex matched against the full URL. A match adds
            // the URL to ignored with reason "excluded". Empty disables it.
            excludePattern : "",
            // Parser removes these session and tracking parameters from URLs.
            sessionParams : "cfid,cftoken,jsessionid,utm_source,utm_medium,utm_campaign,utm_term,utm_content,fbclid,gclid",
            // Records pages that contain each broken link. Successful URLs are
            // removed, so memory holds only queued and failed URLs.
            trackInboundLinks : true,
            // Linking pages kept per URL before the report marks the list capped.
            maxInboundLinks : 10,
            // Checks on-host assets without adding them to the page results.
            // Each asset adds an HTTP request, so this is off by default.
            checkAssets : false,
            // Limits how many unique asset URLs one crawl checks.
            maxAssetChecks : 5000,
            // Collects page images into each page's images array.
            includeImages : false,
            // Collects alternate-language links into each page's alternates array.
            includeHreflang : false,
            // Collects JSON-LD, Open Graph, and HTML video data into each page's videos array.
            includeVideos : false,
            requestTimeout : 10000, // Milliseconds.
            maxBodySize : 5242880, // Jsoup response limit of 5 MB.
            // Limits redirects followed by Jsoup. Playwright uses its own limit.
            maxRedirects : 20,
            // Playwright load state and additional wait after navigation.
            waitStrategy : "networkidle",
            waitMs : 0,
            // Playwright waits for this selector before reading the page. Empty
            // skips the selector wait. requestTimeout limits the wait.
            waitForSelector : "",
            htmlContentTypePattern : "^(text/html|application/xhtml\+xml)(;.*)?$" // Content types that contain HTML.
        };
	}

	/**
	 * onLoad
	 *
	 * Loads the bundled jsoup jar when ColdBox activates the module.
	 */
	function onLoad(){
        // Add jsoup to the application classpath.
        wireBox.getInstance( "loader@cbjavaloader" ).appendPaths( settings.libPath );
	}

}
