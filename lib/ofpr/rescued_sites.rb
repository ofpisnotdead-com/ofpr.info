require 'json'

module Ofpr
  # The community sites served again under /_hosted, read from `db/rescued_sites.json`:
  # the page that lists them all and the few the footer shows.
  module RescuedSites
    FILE = File.expand_path('../../db/rescued_sites.json', __dir__)

    Site = Struct.new(:slug, :name, :years, :address, :banner, :footer, :state, :summary, :path, keyword_init: true) do
      def url = path || "/_hosted/#{slug}/"
    end

    class << self
      def groups
        data['groups'].map { |group| [group['title'], group['sites'].map { |site| build(site) }] }
      end

      def all = groups.flat_map(&:last)

      def footer = all.select(&:footer)

      def state(key) = data['states'].fetch(key)

      private

      def data = @data ||= JSON.parse(File.read(FILE))

      def build(site) = Site.new(**site.transform_keys(&:to_sym))
    end
  end
end
