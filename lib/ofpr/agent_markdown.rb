module Ofpr
  # The same pages as Markdown, for a client that asks for `text/markdown`. Browsers ask
  # for HTML first, so they never see it.
  module AgentMarkdown
    TYPES = %w[text/html text/markdown].freeze

    def markdown? = request.preferred_type(TYPES) == 'text/markdown'

    def respond(view)
      headers['Vary'] = 'Accept'
      return erb(view) unless markdown?

      content_type 'text/markdown; charset=utf-8'
      yield
    end

    def listing_markdown
      items = @articles.map { |article| listing_item(article) }
      more = pager(@pager_base, @start, @total).next_url
      [heading, *items.join("\n"), more && "Older: <#{absolute(more)}>", finding].compact.join("\n\n")
    end

    def group_markdown
      items = @children.map { |child| "- [#{text(child[:label])}](#{absolute(page_url(child[:path]))})" }
      [heading, items.join("\n"), finding].join("\n\n")
    end

    def record_markdown(record)
      byline = [date(record[:published_at]), record[:author].to_s.empty? ? nil : "by #{record[:author]}"].compact
      ["# #{text(Prose.decoded(record[:title]))}", byline.join(' ').then { |line| line.empty? ? nil : line },
       "Page: <#{absolute(page_url(record[:url_path]))}>", record[:body_markdown].to_s.strip]
        .compact.join("\n\n") << "\n"
    end

    def not_found_markdown
      "# Not found\n\nNothing in the OFP.info archive answers at `#{request.path}`. It may never " \
        "have been here, or the link lost part of itself on the way.\n\n#{finding}"
    end

    private

    def heading
      "# OFP.info 3.0 - #{text(Prose.decoded(@page_title))}\n\n> #{App::DESCRIPTION}"
    end

    def listing_item(article)
      title = text(Prose.decoded(article[:title]))
      about = [date(article[:published_at]), section_label_of(article), article[:author]]
        .reject { |part| part.to_s.empty? }
      "- [#{title}](#{absolute(page_url(article[:url_path]))}) - #{about.join(', ')}\n  #{intro(article)}"
    end

    def finding
      "Find more: [sitemap](#{absolute('/sitemap.xml')}), [llms.txt](#{absolute('/llms.txt')}), " \
        "or search at <#{absolute('/search.html')}?searchword=WORDS>."
    end

    def text(value) = value.to_s.gsub(/([\[\]])/, '\\\\\1')
  end
end
