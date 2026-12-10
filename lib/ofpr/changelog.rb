require 'date'
require 'json'

module Ofpr
  # What changed on the site, read from `CHANGELOG.json`, newest first. The updates page
  # and its feed both come from it.
  module Changelog
    Entry = Data.define(:date, :slug, :title, :items) do
      def anchor = "#{date.iso8601}-#{slug}"
    end

    class << self
      def entries
        @entries ||= JSON.parse(File.read(file)).map do |entry|
          Entry.new(date: Date.iso8601(entry['date']), slug: entry['slug'], title: entry['title'],
            items: entry['items'])
        end
      end

      def file = File.join(Ofpr.root, 'CHANGELOG.json')

      # A feed reader resolves nothing against the site, so its links are written out whole.
      def feed_html(entry, base)
        html = "<ul>#{entry.items.map { |item| "<li>#{item}</li>" }.join}</ul>"
        html.gsub(%r{((?:href|src)=")/}) { "#{::Regexp.last_match(1)}#{base}/" }
      end
    end
  end
end
