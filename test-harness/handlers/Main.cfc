/**
 * Handles the test harness home page and sample crawl.
 */
component{

	/**
	 * index
	 *
	 * Renders the test harness home page.
	 */
	any function index( event, rc, prc ){
        event.setView( "main/index" );
	}

    /**
     * crawl
     *
     * Runs a sample crawl against the bundled sample site and dumps the result.
     */
    function crawl( event, rc, prc ) {

        var siteRoot = "http#( CGI.HTTPS == "on" ? "s" : "" )#://#CGI.HTTP_HOST#/tests/resources/sample-site/";

        var crawler = getInstance( "Crawler@cbcrawler" );
        prc.result  = crawler.crawl( urls = siteRoot );

        writeDump( prc.result );

        return "done";

    }

    /**
     * notFound
     *
     * Returns the test harness not-found response.
     */
    function notFound( event, rc, prc ) {
        return "test harness not found"
    }

}
