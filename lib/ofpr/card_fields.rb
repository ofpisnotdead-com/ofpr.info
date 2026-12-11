module Ofpr
  # The fields of an addon card as label and value, whichever way round the old table
  # was written, under the labels the rest of the site uses.
  module CardFields
    # A few cards kept the Czech labels of the site they were copied from.
    LABELS = {'autor' => 'Author', 'velikost' => 'Size', 'ostrov' => 'Island',
              'počet misí' => 'Mission count', 'poèet misí' => 'Mission count'}.freeze

    # A field is one value, so the marks that would make it a heading or a table row are
    # the author's characters: `#TMO#`, `{B|o|G}`.
    def literal(markdown) = markdown.to_s.sub(/\A(\s*)#/, '\\1\\#').gsub(/(?<!\\)\|/, '\\|')

    def card_fields(block)
      return block['rows'].map { |label, value| [card_label(label), value] } if vertical?(block)

      block['rows'].flat_map do |row|
        row.each_with_index.map { |value, at| [card_label(block['labels'][at]), value] }
      end
    end

    # The campaign cards are written a field to a row, the label in front of its value.
    def vertical?(block) = block['labels'].empty? && block['rows'].all? { |row| row.size == 2 }

    def card_label(label) = label && LABELS.fetch(label.to_s.strip.downcase, label)

    # A download in a card rarely says its own size, because the card already does.
    def card_size(block)
      fields = card_fields(block)
      fields.find { |label, _| card_label(label).to_s.casecmp?('size') }&.last
    end
  end
end
