module Ofpr
  module NeedPages
    GENERIC = %w[addon addons pack mod the and for ofp version update updated release released new beta final].freeze

    # The page a needed file is about: the story whose own card offers it, else a story
    # with no card of its own - a release announcement - preferring one whose title
    # names it. A mission or an addon that carries the file beside its own card is about
    # something else.
    def needs_pages(items)
      urls = items.filter_map { |item| item['url'] if item['kind'] == 'file' }
      found = Article.pages_for(urls, besides: @article&.[](:url_path))
      items.each_with_object({}) do |item, pages|
        page = page_for(found.fetch(item['url'], []), item)
        pages[item['url']] ||= page[:url_path] if page
      end
    end

    def page_for(rows, item)
      rows.reject { |row| row[:carded] && row[:type] != 'card' }
        .min_by.with_index { |row, at| [page_rank(row, item), at] }
    end

    def page_rank(row, item)
      return 0 if row[:type] == 'card'

      named?(row[:title], item['name']) ? 1 : 2
    end

    def named?(title, name)
      words(title).any? { |word| words(name).any? { |other| word[0, 4] == other[0, 4] } }
    end

    def words(text) = text.to_s.downcase.scan(/[a-z]{3,}/) - GENERIC
  end
end
