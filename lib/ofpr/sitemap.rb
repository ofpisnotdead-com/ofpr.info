module Ofpr
  # Every page a crawler should know about, as a path and when it last changed.
  module Sitemap
    Entry = Struct.new(:path, :modified_at)

    TEMPLATES = %w[/updates /history /rescued-sites].freeze
    TTL = 86_400

    @kept = nil
    @lock = Mutex.new

    class << self
      # One copy only, so a request under a made-up host replaces it rather than adds one.
      def cached(base_url)
        @lock.synchronize do
          now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
          return @kept[:xml] if @kept && @kept[:base_url] == base_url && now - @kept[:at] < TTL

          @kept = {base_url: base_url, xml: yield, at: now}
          @kept[:xml]
        end
      end

      def clear = @lock.synchronize { @kept = nil }

      def robots(base_url) = "User-agent: *\nDisallow: /search\n\nSitemap: #{base_url}/sitemap.xml\n"

      def entries = listings + templates + rescued_sites + rows(Page.dataset) + rows(Article.dataset)

      private

      def listings
        Menu::ITEMS.flat_map { |item| [item, *item[:children]] }
          .map { |item| item[:path] }
          .reject { |path| path == '/search' }
          .map { |path| Entry.new(path, nil) }
      end

      def templates = TEMPLATES.map { |path| Entry.new(path, nil) }

      def rescued_sites
        RescuedSites.all.map(&:url).select { |url| url.start_with?('/') }.uniq.map { |url| Entry.new(url, nil) }
      end

      def rows(dataset)
        dataset.order(:url_path).select_map(%i[url_path modified_at]).map { |path, time| Entry.new(path, time) }
      end
    end
  end
end
