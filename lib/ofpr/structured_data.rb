require 'json'

require_relative 'prose'

module Ofpr
  # The schema.org Article block the rebuild puts in the head of every article page.
  class StructuredData
    SITE = 'OFP.info 3.0'.freeze
    KEYWORDS = 'ofp, operation, flashpoint, operationflashpoint, arma, cold, war, assault, cwa, ' \
               'coldwarassault, bohemia, interactive, bohemiainteractive, ofpinfo, ofprinfo, ' \
               'ofp.info, ofpr.info, ofp.gamepark.cz'.freeze

    # The schema.org WebSite block of the front page, with the search it answers.
    class WebSite
      def initialize(base_url, description)
        @base_url = base_url
        @description = description
      end

      def to_json(*)
        JSON.pretty_generate(
          '@context' => 'https://schema.org',
          '@type' => 'WebSite',
          'name' => SITE,
          'url' => "#{@base_url}/",
          'description' => @description,
          'inLanguage' => 'en',
          'potentialAction' => {
            '@type' => 'SearchAction',
            'target' => "#{@base_url}/search.html?searchword={search_term_string}",
            'query-input' => 'required name=search_term_string'
          }
        )
      end
    end

    # Who stands behind the site, for a reader that wants to know what it is.
    class Organization
      TOPICS = ['Operation Flashpoint', 'Arma: Cold War Assault', 'Operation Flashpoint addons',
                'Operation Flashpoint missions', 'Operation Flashpoint mods'].freeze

      def initialize(base_url, description, repo)
        @base_url = base_url
        @description = description
        @repo = repo
      end

      def to_json(*)
        JSON.pretty_generate(
          '@context' => 'https://schema.org',
          '@type' => 'Organization',
          'name' => SITE,
          'alternateName' => %w[OFP.info OFPR.info],
          'url' => "#{@base_url}/",
          'logo' => "#{@base_url}/images/banner.png",
          'description' => @description,
          'knowsAbout' => TOPICS,
          'sameAs' => [@repo],
          'contactPoint' => {'@type' => 'ContactPoint', 'contactType' => 'customer support',
                             'url' => "#{@repo}/issues/new"}
        )
      end
    end

    def initialize(article)
      @article = article
    end

    def to_json(*)
      JSON.pretty_generate(
        '@context' => 'https://schema.org',
        '@type' => 'Article',
        'mainEntityOfPage' => {'@type' => 'WebPage', '@id' => url},
        'url' => url,
        'headline' => "#{SITE} - #{Prose.decoded(@article[:title])}",
        'datePublished' => stamp(@article[:published_at]),
        'dateModified' => stamp(@article[:modified_at]),
        'author' => {'@type' => 'Person', 'name' => @article[:author], 'url' => '/'},
        'publisher' => publisher,
        'articleSection' => section,
        'keywords' => KEYWORDS,
        'description' => description,
        'articleBody' => description
      )
    end

    private

    def description = Prose.decoded(@article[:description])

    def url = @article[:url_path]

    def section = @article[:section].to_s.empty? ? '/' : @article[:section]

    def stamp(time) = time&.strftime('%F %T').to_s

    def publisher
      {'@type' => 'Organization', 'name' => SITE, 'url' => '/',
       'logo' => {'@type' => 'ImageObject', 'name' => SITE, 'width' => '', 'height' => '',
                  'url' => '/'}}
    end
  end
end
