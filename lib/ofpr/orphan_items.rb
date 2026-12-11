require 'nokogiri'

module Ofpr
  # List items written with no list around them, which a browser still drew as one list.
  module OrphanItems
    LISTS = %w[ul ol].freeze
    # An emphasis left open around the items is handled where emphasis is written.
    EMPHASIS = %w[b strong i em].freeze

    def self.list(fragment)
      fragment.css('li').each do |item|
        next if listed?(item)

        run = [item]
        run << run.last.next_sibling while run_on?(run.last.next_sibling)
        list = Nokogiri::XML::Node.new('ul', item.document)
        item.add_previous_sibling(list)
        run.each { |node| list.add_child(node) }
      end
    end

    # In a list already, or in an emphasis left open around items, which the parser closes
    # and opens again inside the next item.
    def self.listed?(item)
      return true if item.ancestors.any? { |up| LISTS.include?(up.name) } || EMPHASIS.include?(item.parent&.name)

      before = item.previous_element
      EMPHASIS.include?(before&.name) && !before.css('li').empty?
    end

    def self.run_on?(node) = node&.name == 'li' || (node&.text? && node.text.strip.empty?)
  end
end
