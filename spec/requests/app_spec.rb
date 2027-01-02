RSpec.describe 'the site', type: :request do
  def app = Ofpr::App

  describe 'the front river' do
    it 'serves the newest articles first' do
      insert_article(id: 1, url_path: '/1-older', title: 'Older', published_at: Time.utc(2003, 1, 1))
      insert_article(id: 2, url_path: '/2-newer', title: 'Newer', published_at: Time.utc(2004, 1, 1))

      get '/'

      expect(last_response).to be_ok
      expect(last_response.body.index('Newer')).to be < last_response.body.index('Older')
    end

    it 'pages ten at a time' do
      11.times { |i| insert_article(id: i + 1, url_path: "/#{i + 1}-a", title: "Article #{i}") }

      get '/', start: 10

      expect(last_response.body.scan('<article class="item">').size).to eq(1)
    end

    it 'shows the whole of every body when the listing is expanded' do
      insert_article(id: 1, url_path: '/1-a', body_html: '<p>The opening.</p><p>And the rest of it.</p>')

      get '/', expand: '1'

      expect(last_response.body).to include('<article class="entry">')
      expect(last_response.body).to include('<p>And the rest of it.</p>')
    end

    it 'stays expanded from one page to the next' do
      11.times { |i| insert_article(id: i + 1, url_path: "/#{i + 1}-a") }

      get '/', expand: '1'

      expect(last_response.body).to include('/?expand=1&amp;start=10">Next')
    end

    it 'pages an expanded listing by the limit asked for, from one page to the next' do
      25.times { |i| insert_article(id: i + 1, url_path: "/#{i + 1}-a") }

      get '/', expand: '1', limit: '20'

      expect(last_response.body.scan('<article class="entry">').size).to eq(20)
      expect(last_response.body).to include('/?expand=1&amp;limit=20&amp;start=20">Next')

      get '/', expand: '1', limit: '20', start: '20'

      expect(last_response.body.scan('<article class="entry">').size).to eq(5)
    end

    it 'holds an expanded listing to a thousand a page' do
      row = ported({slug: 'a', section: '', title: 'A', body_html: '<p>body</p>'})
      Ofpr::Article.dataset.multi_insert(Array.new(1001) { |i| row.merge(id: i + 1, url_path: "/#{i + 1}-a") })

      get '/', expand: '1', limit: '5000'

      expect(last_response.body.scan('<article class="entry">').size).to eq(1000)
      expect(last_response.body).to include('/?expand=1&amp;limit=1000&amp;start=1000">Next')
    end

    it 'gives the content the whole column, and takes an old wide=1 as the plain page' do
      11.times { |i| insert_article(id: i + 1, url_path: "/#{i + 1}-a") }

      get '/', wide: '1'

      expect(last_response.body).to include('<main class="page">')
      expect(last_response.body).not_to include('<aside')
      expect(last_response.body).to include('/?start=10">Next')
    end

    it 'lets a page take the whole window with wide=2 and keeps it from one page to the next' do
      11.times { |i| insert_article(id: i + 1, url_path: "/#{i + 1}-a") }

      get '/', wide: '2'

      expect(last_response.body).to include('<main class="page page--full">')
      expect(last_response.body).to include('/?wide=2&amp;start=10">Next')
    end

    it 'links the first and the last page and takes a page number typed in' do
      75.times { |i| insert_article(id: i + 1, url_path: "/#{i + 1}-a") }

      get '/', start: '30'

      expect(last_response.body).to include('href="/?start=0">First', 'href="/?start=70">Last',
        '<form class="pager__jump" action="/" method="get">', 'max="8"')

      get '/', page: '5', wide: '2'

      expect(last_response).to be_redirect
      expect(last_response.location).to end_with('/?wide=2&start=40')

      get '/', page: '500'
      expect(last_response.location).to end_with('/?start=70')
    end

    it 'gives a listing of two pages the same pager' do
      11.times { |i| insert_article(id: i + 1, url_path: "/#{i + 1}-a") }

      get '/'

      expect(last_response.body).to include('<span class="pager__step">First</span>',
        'href="/?start=10">Last', 'max="2"')
    end

    it 'ignores a limit on a listing that is not expanded' do
      11.times { |i| insert_article(id: i + 1, url_path: "/#{i + 1}-a") }

      get '/', limit: '100'

      expect(last_response.body.scan('<article class="item">').size).to eq(10)
    end

    it 'serves the river at the url the original php used too' do
      insert_article(id: 1, url_path: '/1-a', title: 'An item')

      get '/index.php'

      expect(last_response).to be_ok
      expect(last_response.body).to include('An item')
    end
  end

  describe 'what a page says when it is shared' do
    it 'shares an article with its own picture, at full size' do
      insert_article(id: 1, url_path: '/1-a', title: 'A thing',
        body_html: '<a href="/ofpgm/big.jpg"><img src="/ofpgm/small.jpg"></a>')

      get '/1-a.html'

      expect(last_response.body).to include('<meta property="og:image" content="http://example.org/ofpgm/big.jpg">')
      expect(last_response.body).to include('<meta property="og:type" content="article">')
    end

    it 'shares the site card rather than a thumbnail with nothing behind it' do
      insert_page(body_html: '<a href="/mods.html#one"><img src="/ofpgm/mods-shot.gif"></a>')

      get '/mods.html'

      expect(last_response.body).to include('<meta property="og:image" content="http://example.org/images/share.jpg">')
    end

    it 'decodes text the capture encoded twice' do
      insert_page(description: 'Click a mod&amp;#39;s banner')

      get '/mods.html'

      expect(last_response.body).to include('Click a mod&#39;s banner')
      expect(last_response.body).not_to include('&amp;#39;')
    end

    it 'decodes the named entities CGI leaves alone' do
      insert_page(description: 'Spooner[541 kB] &amp;nbsp; FTP#2')

      get '/mods.html'

      expect(last_response.body).to include("Spooner[541 kB] \u00A0 FTP#2")
      expect(last_response.body).not_to include('nbsp')
    end

    it 'shares the site card and the site description on a listing' do
      insert_article(id: 1, url_path: '/1-a', title: 'A thing')

      get '/'

      expect(last_response.body).to include('<meta property="og:image" content="http://example.org/images/share.jpg">')
      expect(last_response.body).to include('<meta property="og:type" content="website">')
      expect(last_response.body).to include(Ofpr::App::DESCRIPTION)
      expect(last_response.body).to include('content="News - The Operation Flashpoint archive"')
    end
  end

  describe 'a menu page' do
    it 'renders its body' do
      insert_page(body_html: '<p>every mod</p>')

      get '/mods'

      expect(last_response).to be_ok
      expect(last_response.body).to include('every mod')
    end

    it 'is not listed in the river' do
      insert_page

      get '/'

      expect(last_response.body).not_to include('<article class="item">')
    end
  end

  describe 'an article' do
    it 'starts the headings of a body at h2 and gives its pictures their size' do
      insert_article(body_html: '<h3>Mods</h3><p>Rated <img src="/ofpgm/campaigns/screenshots/001.JPG"> by us</p>')

      get '/1-a-thing.html'

      expect(last_response.body).to include('<h2 id="mods">Mods</h2>')
      expect(last_response.body).to include('<img src="/ofpgm/campaigns/screenshots/001.JPG" width="240" height="200"')
    end

    it 'serves a root url' do
      insert_article(id: 2679, url_path: '/2679-opflashpoint-it', title: 'opflashpoint.it')

      get '/2679-opflashpoint-it'

      expect(last_response).to be_ok
      expect(last_response.body).to include('opflashpoint.it')
    end

    it 'serves a url nested under a section' do
      insert_article(id: 304, url_path: '/utilities/304-fraps-2-0-0-demo', title: 'Fraps',
        section: 'utilities')

      get '/utilities/304-fraps-2-0-0-demo'

      expect(last_response).to be_ok
      expect(last_response.body).to include('Fraps')
    end

    it 'serves an article two levels deep, where the addon database lives' do
      insert_article(id: 2232, url_path: '/addons/aircrafts/2232-franze-s-f-a-18e-f',
        title: "Franze's F/A-18E/F", section: 'addons/aircrafts')

      get '/addons/aircrafts/2232-franze-s-f-a-18e-f'

      expect(last_response).to be_ok
      expect(last_response.body).to include('F/A-18E/F')
    end

    it 'renders the body from the blocks the import read off it' do
      insert_article(body_html: '<b>bold</b> and <a href="/x.html">a link</a>')

      get '/1-a-thing'

      expect(last_response.body).to include('<strong>bold</strong>')
      expect(last_response.body).to include('<a href="/x.html">a link</a>')
    end

    it 'lays a download out from the block rather than printing its button' do
      insert_article(body_html: '<a href="https://files.ofpisnotdead.com/files/ofpd/x.rar">' \
                                '<img src="/ofpgm/images/downloadftp1.jpg"></a>')

      get '/1-a-thing'

      expect(last_response.body).to include('class="download"')
      expect(last_response.body).to include('<span class="download__about">x.rar</span>')
      expect(last_response.body).not_to include('downloadftp1.jpg')
    end

    it 'answers 404 for an id it does not have' do
      get '/99999-nothing-here'

      expect(last_response.status).to eq(404)
    end
  end

  describe 'a section listing' do
    # Joomla stored the category as the path its files sat under. The captured page
    # titles call it what the menu calls it, and so does the rebuild.
    it 'names the section the way the site named it, not the way Joomla filed it' do
      insert_article(id: 5, url_path: '/addons/vehicles/5-a-van', title: 'A van',
        section: 'addons/vehicles', section_label: 'unofaddons/vehicles')

      get '/addons/vehicles.html'

      expect(last_response.body).to include('<title>OFP.info 3.0 - Vehicles</title>')
      expect(last_response.body).not_to include('unofaddons/vehicles')
    end

    it 'leads an article with the trail the menu gives it' do
      insert_article(id: 5, url_path: '/addons/vehicles/5-a-van', title: 'A van',
        section: 'addons/vehicles', section_label: 'unofaddons/vehicles')

      get '/addons/vehicles/5-a-van.html'

      expect(last_response.body)
        .to include('<p class="crumbs"><a href="/addons.html">Addons</a> / ' \
                    '<a href="/addons/vehicles.html">Vehicles</a> / A van</p>')
    end

    it 'serves the articles of that section' do
      insert_article(id: 5, url_path: '/5-a-plane', title: 'A plane', section: 'addons/aircrafts')

      get '/addons/aircrafts'

      expect(last_response).to be_ok
      expect(last_response.body).to include('A plane')
    end

    it 'answers 404 for a section with nothing in it' do
      get '/addons/boats'

      expect(last_response.status).to eq(404)
    end
  end

  describe 'the rescued sites' do
    it 'lists every rescued site with how much of it survives' do
      get '/rescued-sites.html'

      expect(last_response.status).to eq(200)
      expect(last_response.body)
        .to include('href="/_hosted/swissmod/"', 'Layout redrawn', 'href="/_hosted/ofpforum/forum/"')
    end

    it 'is linked from the footer by name rather than by a row of buttons' do
      get '/rescued-sites'

      expect(last_response.body).to include('<a href="/rescued-sites.html">Rescued sites</a>')
      expect(last_response.body).not_to include('footer__hosted')
    end
  end

  describe 'an author' do
    it 'lists every story the author wrote, linked from each byline' do
      insert_article(id: 1, url_path: '/1-a', title: 'By the killer', author: 'Serial_Killer')
      insert_article(id: 2, url_path: '/2-b', title: 'By Cervo', author: 'Cervo')

      get '/author/serial-killer.html'

      expect(last_response).to be_ok
      expect(last_response.body).to include('News by Serial_Killer', 'By the killer')
      expect(last_response.body).not_to include('By Cervo')

      get '/1-a.html'
      expect(last_response.body).to include('<a rel="author" href="/author/serial-killer.html">Serial_Killer</a>')
    end

    it 'sends the old profile address to the author rather than to the story of that number' do
      insert_article(id: 635, url_path: '/addons/weapons/635-fn-herstal', author: 'SNK')
      insert_article(id: 10_673, url_path: '/10673-pfc', author: 'RozekPoland')

      get '/author/635-rozekpoland'

      expect(last_response.status).to eq(301)
      expect(last_response.location).to end_with('/author/rozekpoland.html')
    end

    it 'answers 404 for a name nobody wrote under' do
      get '/author/nobody.html'

      expect(last_response.status).to eq(404)
    end
  end

  # The headings in the menu hold no articles of their own, so without these they would
  # be the only items that go nowhere.
  describe 'a menu group' do
    it 'lists the sections that hang under it, with their counts' do
      insert_article(id: 5, url_path: '/addons/vehicles/5-a-van', title: 'A van',
        section: 'addons/vehicles')

      get '/addons.html'

      expect(last_response).to be_ok
      expect(last_response.body).to include('<title>OFP.info 3.0 - Addons</title>')
      expect(last_response.body).to include('href="/addons/vehicles.html"')
      expect(last_response.body).to include('Weapons')
    end

    it 'lists the pages about the old site under Archive, without a count beside them' do
      get '/archive.html'

      expect(last_response).to be_ok
      expect(last_response.body).to include('href="/history.html"', 'href="/convert.html"',
        'href="/_hosted/ofpforum/forum/"')
      expect(last_response.body[%r{<ul class="groups">.*?</ul>}m]).not_to include('group__count')
    end

    it 'calls the utilities Tools, under Utilities beside the patches, at the address they had' do
      insert_article(id: 6, url_path: '/utilities/6-a-tool', title: 'A tool', section: 'utilities')

      get '/utilities.html'

      expect(last_response.body).to include('<title>OFP.info 3.0 - Tools</title>')
      expect(last_response.body)
        .to include('<a class="menu__parent" href="/resources.html" aria-current="page">Utilities</a>')
    end

    it 'keeps the old tutorials and wallpapers, with their downloads, under Utilities' do
      get '/tutorials.html'

      expect(last_response).to be_ok
      expect(last_response.body).to include('Teleport &amp; Rotation', 'files/ofpd/tutorials/Teleport.zip',
        'this inflame true')

      get '/wallpapers.html'

      expect(last_response).to be_ok
      expect(last_response.body).to include('By CatKuba, 1024x768', 'files/ofpd/wp/ambush.zip',
        'The download was not kept')
    end

    it 'shows every Screen of the Week under Archive, with who took it where the old post said' do
      get '/screen-of-the-week.html'

      expect(last_response).to be_ok
      expect(last_response.body.scan('class="weekly__screen"').size).to eq(151)
      expect(last_response.body).to include('No. 152', 'by Linker Split, 22 April 2007', 'by an unknown player')
    end

    it 'answers 404 for a path that is neither a group nor a section' do
      get '/nothing-like-that.html'

      expect(last_response.status).to eq(404)
    end
  end

  describe 'search' do
    before do
      insert_article(id: 1, url_path: '/1-desert', title: 'Desert storm mission',
        published_at: Time.utc(2003, 1, 1))
      insert_article(id: 2, url_path: '/2-island', title: 'An island',
        body_html: '<p>a desert island</p>', published_at: Time.utc(2004, 1, 1))
    end

    it 'says how many it found' do
      get '/search', searchword: 'desert', ordering: 'newest', searchphrase: 'all'

      expect(last_response).to be_ok
      expect(last_response.body).to include('2 results for')
    end

    it 'pages through the results with the query kept' do
      (3..12).each do |id|
        insert_article(id: id, url_path: "/#{id}-sand", title: "Desert sand #{id}",
          published_at: Time.utc(2005, 1, id))
      end

      get '/search', searchword: 'desert', ordering: 'oldest', searchphrase: 'all'
      next_url = last_response.body[/href="([^"]*)">Next/, 1]
      get CGI.unescapeHTML(next_url)

      expect(last_response.body).to include('name="page" value="2" min="1" max="2"')
      expect(last_response.body).to include('sand 12')
    end

    it 'shows as many results a page as asked, and keeps the size in the page links' do
      (3..13).each do |id|
        insert_article(id: id, url_path: "/#{id}-sand", title: "Desert sand #{id}",
          published_at: Time.utc(2005, 1, id))
      end

      get '/search', searchword: 'desert'
      expect(last_response.body).to include('searchphrase=all&amp;start=10">Next')

      get '/search', searchword: 'desert', limit: '5'
      expect(last_response.body.scan('class="result"').size).to eq(5)
      expect(last_response.body).to include('&amp;limit=5&amp;start=5">Next')
      expect(last_response.body).to include('<option value="5" selected>')
    end

    it 'keeps the search when a page number is typed in' do
      (3..40).each { |id| insert_article(id: id, url_path: "/#{id}-sand", title: "Desert sand #{id}") }

      get '/search', searchword: 'desert sand', limit: '5'

      expect(last_response.body).to include('<input type="hidden" name="searchword" value="desert sand">')

      get '/search', searchword: 'desert sand', ordering: 'newest', searchphrase: 'all', limit: '5', page: '3'

      expect(last_response.location)
        .to end_with('searchword=desert+sand&ordering=newest&searchphrase=all&limit=5&start=10')
    end

    # The stored html has no spaces between an addon card's cells, so an excerpt taken
    # from it comes out as `AuthorSizeTheSun`. The port holds them apart.
    it 'reads the excerpt off the port, with the cells of a card held apart' do
      insert_article(id: 3, url_path: '/3-a-van', title: 'A van', section: 'addons/vehicles',
        body_html: '<table><tr><td>Author<td>Size<tr><td><b>TheSun</b><td><b>[5,5 MB]</b></table>')

      get '/search', searchword: 'thesun'

      expect(last_response.body)
        .to include('Author Size <span class="highlight">TheSun</span> 5,5 MB')
    end

    it 'marks every term once, never inside the mark of another or an entity' do
      insert_article(id: 3, url_path: '/3-mig', title: 'MiG&#039;s 21', published_at: Time.utc(2006, 1, 1))

      get '/search', searchword: "mig's"

      expect(last_response.body)
        .to include('<span class="highlight">MiG</span>&#039;<span class="highlight">s</span> 21')
    end

    it 'searches the body as well as the title' do
      get '/search', searchword: 'island'

      expect(last_response.body).to include('/2-island')
    end

    it 'requires every term for searchphrase=all' do
      get '/search', searchword: 'desert jungle', searchphrase: 'all'

      expect(last_response.body).to include('0 results for')
    end

    it 'takes the header module post to the search url the site served' do
      post '/', searchword: 'desert', task: 'search', option: 'com_search'

      expect(last_response.status).to eq(303)
      expect(last_response.headers['location'])
        .to end_with('/search.html?searchword=desert&ordering=newest&searchphrase=all')
    end

    # With no keyword the site still renders the form, and no result list.
    it 'renders the form and no results when given no keyword' do
      get '/search', searchword: ''

      expect(last_response.body).to include('class="finder"')
      expect(last_response.body).not_to include('results for')
      expect(last_response.body).not_to include('class="results"')
    end
  end

  describe 'the url scheme' do
    it 'links a listing and an article with the suffix the site served' do
      insert_article(id: 2232, url_path: '/addons/aircrafts/2232-franze', title: 'Franze',
        section: 'addons/aircrafts')

      get '/addons/aircrafts.html'

      expect(last_response).to be_ok
      expect(last_response.body).to include('href="/addons/aircrafts/2232-franze.html"')
    end

    it 'leaves the river at the root, which carried no suffix' do
      insert_article(id: 1, url_path: '/1-a', title: 'An item')

      get '/'

      expect(last_response.body).to include('<link href="http://example.org/" rel="canonical"')
    end

    it 'still answers without the suffix' do
      insert_article(id: 2679, url_path: '/2679-opflashpoint-it', title: 'opflashpoint.it')

      get '/2679-opflashpoint-it'

      expect(last_response).to be_ok
    end
  end

  describe 'the error page' do
    it 'answers 404 with the archive own wording and somewhere to go next' do
      get '/no-such-page'

      expect(last_response.status).to eq(404)
      expect(last_response.body).to include('Nothing at that address')
      expect(last_response.body).to include('action="/search.html"')
    end

    it 'names no canonical page for an address that is not one' do
      get '/robots-old.txt'

      expect(last_response.body).not_to include('rel="canonical"')
      expect(last_response.body).not_to include('og:url')
    end
  end

  describe 'what crawlers read' do
    before { Ofpr::Sitemap.clear }

    it 'heads the front page and describes the site to machines' do
      insert_article(id: 1, url_path: '/1-a', title: 'An item')

      get '/'

      expect(last_response.body).to include('<h1 class="visually-hidden">OFP.info 3.0 - News</h1>')
      expect(last_response.body).to include('"@type": "WebSite"')
      expect(last_response.body).to include('http://example.org/search.html?searchword={search_term_string}')
    end

    it 'points robots at the sitemap' do
      get '/robots.txt'

      expect(last_response.content_type).to start_with('text/plain')
      expect(last_response.body).to include('Sitemap: http://example.org/sitemap.xml')
    end

    it 'lists the listings and every article in the sitemap' do
      insert_article(id: 2232, url_path: '/addons/aircrafts/2232-franze', section: 'addons/aircrafts',
        modified_at: Time.utc(2005, 6, 1))

      get '/sitemap.xml'

      expect(last_response.body).to include('<loc>http://example.org/</loc>')
      expect(last_response.body).to include('<loc>http://example.org/addons/aircrafts.html</loc>')
      expect(last_response.body)
        .to include('<loc>http://example.org/addons/aircrafts/2232-franze.html</loc><lastmod>2005-06-01</lastmod>')
      expect(last_response.body).not_to include('/search')
    end

    it 'tells machines who runs the site and where to reach them' do
      get '/'

      expect(last_response.body).to include('"@type": "Organization"')
      expect(last_response.body).to include('"url": "https://github.com/ofpisnotdead-com/ofpr.info/issues/new"')
    end

    it 'tells agents when the archive is the right place to look' do
      get '/llms.txt'

      expect(last_response.content_type).to start_with('text/plain')
      expect(last_response.body).to start_with("# OFP.info 3.0\n\n> ")
      expect(last_response.body).to include('## When to use this')
      expect(last_response.body).to include('- [Weapons](http://example.org/addons/weapons.html)')
    end

    it 'answers the icon browsers ask for at the root' do
      get '/favicon.ico'

      expect(last_response).to be_ok
      expect(last_response.body).to eq(File.binread(File.join(Ofpr.root, 'public/images/favicon.ico')))
    end

    it 'keeps the sitemap it rendered rather than asking the database again' do
      get '/sitemap.xml'
      insert_article(id: 7, url_path: '/7-later')
      get '/sitemap.xml'

      expect(last_response.body).not_to include('7-later')
    end
  end

  describe 'answering in markdown' do
    def markdown(path) = get(path, {}, {'HTTP_ACCEPT' => 'text/markdown'})

    it 'answers the front page in markdown when asked' do
      insert_article(id: 1, url_path: '/1-a-thing', title: 'A thing', published_at: Time.utc(2004, 3, 7))

      markdown '/'

      expect(last_response.content_type).to eq('text/markdown; charset=utf-8')
      expect(last_response.headers['Vary']).to eq('Accept')
      expect(last_response.body).to start_with('# OFP.info 3.0 - News')
      expect(last_response.body).to include('- [A thing](http://example.org/1-a-thing.html) - 7 March 2004')
    end

    it 'still sends a browser html, and says the answer depends on what was asked' do
      get '/', {}, {'HTTP_ACCEPT' => 'text/html,application/xhtml+xml,*/*;q=0.8'}

      expect(last_response.content_type).to start_with('text/html')
      expect(last_response.headers['Vary']).to eq('Accept')
    end

    it 'answers an article with the markdown its body was ported to' do
      insert_article(id: 2, url_path: '/2-b', title: 'B', author: 'Bojler', body_html: '<p>The <b>body</b>.</p>')

      markdown '/2-b.html'

      expect(last_response.body).to start_with("# B\n\n")
      expect(last_response.body).to include('by Bojler')
      expect(last_response.body).to include('The **body**.')
    end

    it 'keeps a missing page a 404, with a way on in markdown' do
      markdown '/no-such-page'

      expect(last_response.status).to eq(404)
      expect(last_response.content_type).to eq('text/markdown; charset=utf-8')
      expect(last_response.body).to include('[sitemap](http://example.org/sitemap.xml)')
    end
  end

  describe 'reporting a problem' do
    it 'names the page in the link, so a report says which one it is about' do
      insert_article(id: 2679, url_path: '/2679-opflashpoint-it', title: 'opflashpoint.it')

      get '/2679-opflashpoint-it.html'

      expect(last_response.body)
        .to include('https://github.com/ofpisnotdead-com/ofpr.info/issues/new' \
                    '?body=Page%3A+%2F2679-opflashpoint-it.html')
    end

    it 'sends a question to the community discord' do
      get '/'

      expect(last_response.body)
        .to include('href="https://discord.gg/qkpsfJHcSB">Ask on Discord</a>')
    end
  end

  describe 'the failure page' do
    # Specs let exceptions through so a failing example shows its backtrace; production
    # does not, and this is what it serves instead.
    it 'serves the site own page when something raises' do
      allow(Ofpr::Article).to receive(:river).and_raise('the database went away')
      Ofpr::App.set(:raise_errors, false)
      Ofpr::App.set(:show_exceptions, false)

      get '/'

      expect(last_response.status).to eq(500)
      expect(last_response.body).to include('Something went wrong')
    ensure
      Ofpr::App.set(:raise_errors, true)
      Ofpr::App.set(:show_exceptions, false)
    end
  end

  describe 'the health endpoint' do
    # A pod that cannot reach postgres should still answer the probe, so this must not
    # touch the database.
    it 'answers without asking the database anything' do
      allow(Ofpr::Article).to receive(:dataset).and_raise('the database is gone')

      get '/healthz'

      expect(last_response).to be_ok
      expect(last_response.body).to eq("ok\n")
    end
  end

  describe 'the picture path' do
    it 'points a picture straight at the cdn rather than at the redirect' do
      insert_article(body_html: '<img src="/ofpgm/news/a.jpg">')
      Ofpr::App.set(:cdn_base, 'https://files.example.com/files/ofpgm')

      get '/1-a-thing.html'

      expect(last_response.body).to include('src="https://files.example.com/files/ofpgm/news/a.jpg"')
    ensure
      Ofpr::App.set(:cdn_base, '')
    end

    it 'leaves the path alone when no cdn is configured' do
      insert_article(body_html: '<img src="/ofpgm/news/a.jpg">')

      get '/1-a-thing.html'

      expect(last_response.body).to include('src="/ofpgm/news/a.jpg"')
    end
  end

  describe 'the image path' do
    it 'redirects a captured ofpgm url to the cdn' do
      Ofpr::App.set(:cdn_base, 'https://files.example.com/ofpr')

      get '/ofpgm/news/pics2/frapss.jpg'

      expect(last_response.status).to eq(301)
      expect(last_response['Location']).to eq('https://files.example.com/ofpr/news/pics2/frapss.jpg')
    ensure
      Ofpr::App.set(:cdn_base, '')
    end

    it 'answers 404 when no cdn is configured' do
      get '/ofpgm/news/pics2/frapss.jpg'

      expect(last_response.status).to eq(404)
    end

    it 'redirects a picture at its old ofp.info path to the cdn' do
      Ofpr::App.set(:cdn_base, 'https://files.example.com/ofpr')

      get '/news/pics3/OFPInfoShot04.jpg'

      expect(last_response.status).to eq(301)
      expect(last_response['Location']).to eq('https://files.example.com/ofpr/news/pics3/OFPInfoShot04.jpg')
    ensure
      Ofpr::App.set(:cdn_base, '')
    end
  end

  describe 'what a download needs' do
    it 'shows it in its own panel, with the page of the addon that is that file' do
      jam = 'https://files.ofpisnotdead.com/files/ofpd/unofaddons2/JAM3_FIXED6.rar'
      insert_article(id: 2, url_path: '/addons/weapons/2-jam-3', section: 'addons/weapons',
        body_html: %(<p><a href="#{jam}">DOWNLOAD - JAM 3 [14,2 MB]</a></p>))
      insert_article(id: 3, url_path: '/3-f-18',
        body_html: %(<p>Needed:<br>JAM 3 [14,2 MB] from <a href="#{jam}"><b>FTP#1</b></a></p>))

      get '/3-f-18.html'

      expect(last_response.body).to include('<section class="needs" aria-label="Needed">')
      expect(last_response.body).to include('<span class="need__name">JAM 3</span>')
      expect(last_response.body).to include('href="/addons/weapons/2-jam-3.html">Addon page</a>')
    end

    it 'downloads the one file of an addon page it links to, and keeps a page with several as a page' do
      ftp = 'https://files.ofpisnotdead.com/files/ofpd/unofaddons2'
      insert_article(id: 7, url_path: '/addons/aircrafts/7-ch-53', section: 'addons/aircrafts',
        body_html: %(<p><a href="#{ftp}/SEF_CH53.rar">DOWNLOAD - CH-53 [40 MB]</a></p>))
      insert_article(id: 8, url_path: '/8-two-packs',
        body_html: %(<p><a href="#{ftp}/a.rar">DOWNLOAD - A</a></p><p><a href="#{ftp}/b.rar">DOWNLOAD - B</a></p>))
      needs = ['CH53 PACK [40 MB] from <a href="/addons/aircrafts/7-ch-53.html">FTP#1</a>',
               'TWO PACKS from <a href="/8-two-packs.html">FTP#1</a>']
      insert_article(id: 9, url_path: '/9-mission', body_html: "<p>Needed:<br>#{needs.join('<br>')}</p>")

      get '/9-mission.html'

      expect(last_response.body).to include(%(<a class="need" href="#{ftp}/SEF_CH53.rar">))
      expect(last_response.body).to include('href="/addons/aircrafts/7-ch-53.html">Addon page</a>')
      expect(last_response.body).to include('<a class="need" href="/8-two-packs.html">')
    end
  end

  describe 'a long list of what a download needs' do
    it 'is a table with the total size, every pack shown' do
      packs = (1..9).map { |n| %(Pack #{n} [#{n} MB] from <a href="https://files.ofpisnotdead.com/files/ofpd/p/#{n}.rar">FTP#1</a>) }
      insert_article(id: 4, url_path: '/4-big-island', body_html: "<p>Needed:<br>#{packs.join('<br>')}</p>")

      get '/4-big-island.html'

      expect(last_response.body).to include('9 files, 45 MB')
      expect(last_response.body.scan('<td class="needs__size">').size).to eq(9)
      expect(last_response.body).to include('<td>Pack 9</td>')
    end
  end

  describe 'a missing picture' do
    it 'shows the placeholder for an item without a picture and for the old stand-in' do
      insert_article(id: 5, url_path: '/5-no-picture', title: 'No picture here')
      insert_article(id: 6, url_path: '/6-stand-in', title: 'Old stand-in',
        body_html: '<p><img src="/ofpgm/news/pics/sectionpics/NoAvail.jpg"></p>')

      get '/'

      expect(last_response.body.scan('<span class="missing" role="img" aria-label="No picture">').size).to eq(3)
      expect(last_response.body).not_to include('NoAvail.jpg')
    end
  end

  describe 'a withdrawn article' do
    it 'answers 410 at its url, under any slug, and from its old id' do
      insert_old_id(10_849, 9858)

      ['/9858-area-51-mod-busted.html', '/9858-renamed.html'].each do |path|
        get path

        expect(last_response.status).to eq(410)
        expect(last_response.body).to include('This article is private')
      end

      get '/index.php', showthis: '10849'
      expect(last_response.status).to eq(410)
    end
  end

  describe 'a link kept from the old site' do
    it 'sends an old id to the article the archive serves now' do
      insert_article(id: 9845, url_path: '/9845-a-thing')
      insert_old_id(10_834, 9845)

      get '/index.php', showthis: '10834'

      expect(last_response.status).to eq(301)
      expect(last_response['Location']).to end_with('/9845-a-thing.html')
    end

    it 'answers 404 for an old id the archive does not carry' do
      insert_old_id(2282)

      get '/index.php', showthis: '2282'

      expect(last_response.status).to eq(404)
    end

    it 'sends a bare url to the section the article sits in' do
      insert_article(id: 1978, section: 'addons/aircrafts',
        url_path: '/addons/aircrafts/1978-coast-guard')

      get '/1978-coast-guard.html'

      expect(last_response.status).to eq(301)
      expect(last_response['Location']).to end_with('/addons/aircrafts/1978-coast-guard.html')
    end

    it 'takes the id as the address when the slug and the section disagree with it' do
      insert_article(id: 1978, url_path: '/1978-coast-guard')

      get '/addons/units/1978-whatever-was-typed.html'

      expect(last_response.status).to eq(301)
      expect(last_response['Location']).to end_with('/1978-coast-guard.html')
    end

    it 'answers 404 for an id no article has' do
      get '/4242-nothing-here.html'

      expect(last_response.status).to eq(404)
    end
  end

  describe 'the converter' do
    it 'answers a pasted old link with the url that replaced it' do
      insert_article(id: 9845, url_path: '/9845-a-thing', title: 'A thing')
      insert_old_id(10_834, 9845)

      get '/convert.html', link: 'http://ofp.gamepark.cz/index.php?showthis=10834'

      expect(last_response).to be_ok
      expect(last_response.body).to include('/9845-a-thing.html')
      expect(last_response.body).to include('Old id <strong>10834</strong>')
    end

    it 'says what became of an article the archive left out' do
      insert_old_id(2282)

      get '/convert.html', link: '2282'

      expect(last_response.body).to include('does not carry it')
    end

    it 'offers the form on its own' do
      get '/convert.html'

      expect(last_response).to be_ok
      expect(last_response.body).to include('name="link"')
    end
  end

  describe 'the history page' do
    it 'serves it with or without the suffix, linked from every page' do
      get '/history.html'

      expect(last_response).to be_ok
      expect(last_response.body).to include('ofp.gamepark.cz')

      get '/history'

      expect(last_response).to be_ok
      expect(last_response.body).to include('href="/history')
    end
  end

  describe 'the updates page' do
    it 'serves it with or without the suffix' do
      get '/updates.html'

      expect(last_response).to be_ok
      expect(last_response.body).to include('9 November 2026')

      get '/updates'

      expect(last_response).to be_ok
    end

    it 'counts the dead links it offers for download' do
      get '/updates.html'

      expect(last_response.body).to include(">#{Ofpr::DeadLinks.count('download')}<")
    end

    it 'hands the list over as a file' do
      get '/dead-links.tsv'

      expect(last_response).to be_ok
      expect(last_response.headers['content-disposition']).to include('ofpr-dead-links.tsv')
      expect(last_response.body.lines.grep_v(/\A#/).size).to eq(Ofpr::DeadLinks.all.size + 1)
    end
  end

  describe 'the updates' do
    it 'lists every changelog entry under an anchor of its own' do
      get '/updates.html'

      entries = Ofpr::Changelog.entries
      expect(last_response.body.scan('<section class="update"').size).to eq(entries.size)
      expect(last_response.body).to include(%(id="#{entries.first.anchor}"))
    end

    it 'offers the same entries as a feed, each linking to its anchor' do
      get '/updates.xml'

      expect(last_response.headers['content-type']).to start_with('application/rss+xml')
      feed = last_response.body
      expect(feed.scan('<item>').size).to eq(Ofpr::Changelog.entries.size)
      expect(feed).to include("/updates.html##{Ofpr::Changelog.entries.first.anchor}</link>")
      expect(feed).not_to include('href=&quot;/')
    end

    it 'keeps the changelog newest first' do
      dates = Ofpr::Changelog.entries.map(&:date)
      expect(dates).to eq(dates.sort.reverse)
    end
  end
end
