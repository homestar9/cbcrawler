component{

	/**
	 * configure
	 *
	 * Defines the test harness routes.
	 */
	function configure(){
		setFullRewrites( true );

        route( "crawl/" ).to( "main.crawl" ).end();

		route( ":handler/:action?" ).end();
	}

}