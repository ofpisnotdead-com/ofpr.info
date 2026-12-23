module Ofpr
  # The search page: the query it reads, the results it lists and the terms it marks.
  module Search
    def search_base
      "/search.html?searchword=#{Rack::Utils.escape(@query.word)}" \
        "&ordering=#{@query.ordering}&searchphrase=#{@query.phrase}#{search_limit}"
    end

    def search_limit = @query.per_page == SearchQuery::PER_PAGE ? '' : "&limit=#{@query.per_page}"

    def search_pager
      Pager.new(search_base, @query.offset, @total, per_page: @query.per_page)
    end

    # com_search marks the terms in a result title as well as in its excerpt.
    # Titles arrive from the capture with their entities already encoded, so escaping
    # again would turn &#039; into &amp;#039;.
    def highlight(text)
      terms = @query.terms.sort_by { |term| -term.size }
      return text.to_s if terms.empty?

      text.to_s.gsub(/(&#?\w+;)|#{Regexp.union(terms).source}/i) do
        Regexp.last_match(1) || %(<span class="highlight">#{Regexp.last_match(0)}</span>)
      end
    end

    def search
      @query = SearchQuery.new(word: params['searchword'], phrase: params['searchphrase'],
        ordering: params['ordering'], start: params['start'], limit: params['limit'])
      @page_title = 'Search'
      @canonical = '/search'
      @total, @articles = Article.search(@query)
      jump_to_page(search_pager)
      erb :search
    end

    def search_redirect
      redirect "/search.html?searchword=#{Rack::Utils.escape(params['searchword'].to_s)}" \
               "&ordering=#{params['ordering'] || 'newest'}" \
               "&searchphrase=#{params['searchphrase'] || 'all'}", 303
    end
  end
end
