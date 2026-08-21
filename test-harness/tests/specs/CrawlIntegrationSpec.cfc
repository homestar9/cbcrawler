/**
 * Crawls the bundled sample site over real HTTP with the default Jsoup backend.
 * These examples prove live-crawl behavior end to end: link discovery, robots
 * rules, canonical URLs, failures, and the ignored report.
 */
component extends="coldbox.system.testing.BaseTestCase" appMapping="root" {

	variables.serverRoot = "http#( CGI.HTTPS == "on" ? "s" : "" )#://" & CGI.HTTP_HOST & "/";
	variables.appRoot    = variables.serverRoot & "tests/resources/sample-site/";

	/**
	 * beforeAll
	 *
	 * Runs one shared crawl of the sample site for every example to inspect.
	 */
	function beforeAll(){
		super.beforeAll();
		setup();

		variables.result = getInstance( "Crawler@cbcrawler" ).crawl(
			urls    = [ variables.appRoot ],
			options = { maxCrawlDelay : 0 }
		);
	}

	/**
	 * afterAll
	 *
	 * Restores shared state changed by these specs.
	 */
	function afterAll(){
		super.afterAll();
	}

	/**
	 * run
	 *
	 * Defines the live crawl examples.
	 */
	function run(){
		describe( "a live crawl of the sample site", function(){

			it( "records the linked pages", function(){
				expect( hasPage( variables.appRoot ) ).toBeTrue();
				expect( hasPage( variables.appRoot & "contact.cfm" ) ).toBeTrue();
			} );

			it( "records a canonical page under its canonical URL", function(){
				expect( hasPage( variables.appRoot & "about/" ) ).toBeTrue();
				expect( hasPage( variables.appRoot & "about/index.cfm" ) ).toBeFalse();
			} );

			it( "skips robots-disallowed and nofollow pages and reports why", function(){
				expect( hasPage( variables.appRoot & "disallow.cfm" ) ).toBeFalse();
				expect( hasPage( variables.appRoot & "nofollow.cfm" ) ).toBeFalse();

				var reasons = {};
				for ( var entry in variables.result.ignored ) {
					reasons[ entry.url ] = entry.reason;
				}
				expect( reasons ).toHaveKey( variables.appRoot & "disallow.cfm" );
				expect( reasons[ variables.appRoot & "disallow.cfm" ] ).toBe( "disallowed" );
				expect( reasons ).toHaveKey( variables.appRoot & "nofollow.cfm" );
				expect( reasons[ variables.appRoot & "nofollow.cfm" ] ).toBe( "nofollow" );
			} );

			it( "records a failing link in badUrls", function(){
				expect( variables.result.badUrls ).toHaveKey( variables.appRoot & "missing.cfm" );
			} );

			it( "stamps fetchedAt on every page", function(){
				for ( var page in variables.result.pages ) {
					expect( isDate( page.fetchedAt ) ).toBeTrue();
				}
			} );

			it( "discover() returns the same URLs as a page list", function(){
				var urls = getInstance( "Crawler@cbcrawler" ).discover(
					urls    = [ variables.appRoot ],
					options = { maxCrawlDelay : 0 }
				);
				expect( urls ).toBeArray();
				expect( urls ).toInclude( variables.appRoot );
				expect( urls ).toInclude( variables.appRoot & "contact.cfm" );
			} );

		} );
	}

	/**
	 * hasPage
	 *
	 * Returns whether the shared crawl result contains an exact page URL.
	 */
	private boolean function hasPage( required string url ){
		for ( var page in variables.result.pages ) {
			if ( compare( page.url, arguments.url ) == 0 ) {
				return true;
			}
		}
		return false;
	}

}
