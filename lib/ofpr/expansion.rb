module Ofpr
  # A debugging view of a listing: every body in full, and as many to a page as asked.
  # wide=2 lets the content take the whole window.
  module Expansion
    def expanded? = params.key?('expand')

    def full_width? = params['wide'] == '2'

    def per_page
      limit = params['limit'].to_i if expanded?
      limit&.positive? ? [limit, Article::MAX_PER_PAGE].min : Article::PER_PAGE
    end

    def pager(base, start, total) = Pager.new(listing_base(base), start, total, per_page: per_page)

    # The pager's page box asks for a page by number; the listing answers at its start.
    def jump_to_page(pager) = params.key?('page') && redirect(pager.jump_url(params['page']))

    def listing_base(base)
      query = []
      query << 'expand=1' if expanded?
      query << "limit=#{per_page}" if expanded? && per_page != Article::PER_PAGE
      query << 'wide=2' if full_width?
      query.empty? ? base : "#{base}?#{query.join('&')}"
    end
  end
end
