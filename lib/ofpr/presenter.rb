require_relative 'card_fields'
require_relative 'need_pages'
require_relative 'pictures'

module Ofpr
  # What the templates ask for: the blocks of a body, the pieces of a card, and the
  # small formatting the archive's data needs before it can be printed.
  module Presenter
    include CardFields
    include NeedPages
    include Pictures

    def blocks(record) = record[:body_blocks] || []

    def author_link(article)
      name = Rack::Utils.escape_html(article[:author].to_s)
      slug = Article.author_slug(article[:author])
      slug.empty? ? name : %(<a rel="author" href="#{page_url("/author/#{slug}")}">#{name}</a>)
    end

    def prose(markdown, header_offset: 0)
      Prose.to_html(markdown, header_offset: header_offset).gsub(/<img src="([^"]+)"/) do
        %(<img src="#{asset(Regexp.last_match(1))}"#{picture_size(Regexp.last_match(1))})
      end
    end

    # The page title is the h1, so a body whose headings start lower moves them up to
    # start at h2 rather than skip a level.
    def heading_offset(blocks)
      levels = blocks.select { |block| block['type'] == 'prose' }
        .flat_map { |block| block['markdown'].to_s.scan(/^(\#{1,6}) /).map { |(marks)| marks.size } }
      levels.empty? ? 0 : [2 - levels.min, 0].min
    end

    # A picture lives under `/ofpgm`, which is the mirror in development and the file
    # server in production. Pointing straight at it saves the redirect the route would
    # otherwise answer with, once for every picture on the page.
    def asset(path)
      base = settings.cdn_base.to_s.delete_suffix('/')
      return path if base.empty? || !path.to_s.start_with?('/ofpgm/')

      "#{base}#{path.delete_prefix('/ofpgm')}"
    end

    # A field holds a line, not a paragraph, so the wrapper kramdown puts round it
    # comes off; a link inside it survives.
    def inline(markdown) = Prose.to_html(literal(markdown)).strip.sub(%r{\A<p>(.*)</p>\z}m, '\\1')

    # Most addon entries are a card and nothing else, so when there is no prose the
    # card's own row says what the listing would otherwise leave blank.
    def intro(article)
      opening = blocks(article).find { |block| block['type'] == 'prose' }
      return Prose.plain(opening['markdown'], limit: 190) if opening

      card = blocks(article).find { |block| block['type'] == 'card' }
      card && card_line(card['rows'].first)
    end

    # A flag is all some cells hold, and a listing line has no room for a picture.
    def card_line(row) = row && Prose.plain(row.map { Prose.plain(it) }.reject(&:empty?).join(' - '), limit: 190)

    # The old site linked a file from its button and again from its mirror, and both lead
    # to the same file now.
    def distinct_links(links) = links.uniq { |link| link['url'] }

    UNITS = {'k' => 1.0 / 1024, 'm' => 1.0, 'g' => 1024.0}.freeze

    def needs_items(items)
      found = Article.downloads_at(items.filter_map { |item| item['url'] if item['kind'] == 'page' })
      items.map do |item|
        link = found[item['url']]
        next item unless link

        item.merge('url' => link['url'], 'file' => link['file'], 'mirror' => link['mirror'], 'kind' => 'file',
          'size' => item['size'] || link['size'], 'page' => item['url'])
      end
    end

    def need_page(item, pages)
      item['page'] || (pages[item['url']] && page_url(pages[item['url']]))
    end

    def need_about(item)
      case item['kind']
      when 'file' then download_about(item)
      when 'page' then 'addon page'
      else URI(item['url']).host.to_s.delete_prefix('www.')
      end
    rescue URI::InvalidURIError
      ''
    end

    # Sizes are written as the authors wrote them: `14,2 MB`, `661 KB`, `1 Mb`.
    def needs_total(items)
      sizes = items.filter_map { |item| megabytes(item['size']) }
      return if sizes.size < 2

      total = sizes.sum
      return format('%.1f GB', total / 1024) if total >= 1024

      total >= 10 ? "#{total.round} MB" : format('%.1f MB', total)
    end

    def megabytes(size)
      found = size.to_s.match(/([\d.,]+)\s*([kmg])?b/i)
      found && (found[1].tr(',', '.').to_f * UNITS.fetch(found[2].to_s.downcase, 1.0 / 1024 / 1024))
    end

    # Which mirror a link named is left out: they all lead to the same file server.
    def download_about(link, size = nil)
      [download_label(link), link['file'], link['size'] || size].reject { |part| part.to_s.empty? }.join(' - ')
    end

    LABEL_NOISE = /\A\W*addon'?s\s*:|\[[^\]]*\]|\((?:from\s+)?(?:ftp|mirror)\s*\#?\s*\d\)|
                   \b(?:ftp|mirror)\s*\#?\s*\d\b|\bdown(?:load|olad|lod)\b/ix

    # What the editor called the file, when that says more than the file's own name: a
    # second build "for Ofp 1,46", an optional "Changeable IR signature".
    def download_label(link)
      label = link['label'].to_s.gsub(LABEL_NOISE, ' ').gsub(/\A[\s:,+-]+|[\s:,+-]+\z/, '').squeeze(' ')
      label unless label.empty? || label.casecmp?(File.basename(link['file'].to_s, '.*'))
    end

    def date(time) = time&.strftime('%-d %B %Y')

    def number(count) = count.to_i.to_s.reverse.scan(/\d{1,3}/).join(',').reverse

    def counts = @counts ||= Article.section_counts

    def section_path_of(article) = article[:section].to_s.empty? ? '/' : "/#{article[:section]}"

    def section_label_of(article)
      Menu.label(section_path_of(article)) || article[:section_label].to_s
    end

    def trail(path) = Menu.trail(path)

    # What a search result shows under its title, read off the port like the rest of
    # this side. Escaped before the words are marked, because the port holds the text
    # decoded where the capture held it encoded.
    def excerpt(article)
      highlight(CGI.escapeHTML(Prose.excerpt(body_text(article), @query.terms)))
    end

    def body_text(article)
      blocks(article).filter_map { |block| block_text(block) }.join(' ')
    end

    def block_text(block)
      return Prose.plain(block['markdown']) if block['type'] == 'prose'

      (block['labels'] + block['rows'].flatten).join(' ') if block['type'] == 'card'
    end

    def menu_href(item) = item[:url] || (item[:path] ? page_url(item[:path]) : '#')

    def menu_active?(item) = Menu.holds?(item, nav_path)
  end
end
