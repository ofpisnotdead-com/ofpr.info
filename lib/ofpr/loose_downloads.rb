module Ofpr
  # Downloads the old pages wrote loosely: the size beside the link rather than in its
  # label, or alone on the line under it, and a screenshot made into the button.
  module LooseDownloads
    SIZE = /\A\[?\s*([\d.,]+\s*[kKmMgG]?[bB])\s*\]?\z/

    class << self
      def size(text) = text.to_s.strip[SIZE, 1]&.strip

      # Nothing but links and pictures, give or take the emphasis wrapped round them, a
      # size written after them, and the `+` of an extra file offered as a bullet.
      def bare?(chunk)
        rest = rest_of(chunk)
        rest.empty? || (chunk.match?(Blocks::ELEMENT) && !size(rest).nil?)
      end

      # A download block, with the size written after a single link, and any screenshot
      # that served as its button put back above it.
      def of(block, parts, chunk)
        block[:links].first[:size] ||= size(rest_of(chunk)) if block[:links].one?
        shots = screenshots(parts.map { |part| part[:text] })
        shots.empty? ? block : [{type: 'gallery', pictures: shots}, block]
      end

      # A paragraph holding nothing but a size, under a single download, is that
      # download's size.
      def attach(blocks)
        blocks.each_with_object([]) do |block, out|
          size = block[:type] == 'prose' ? size(block[:markdown]) : nil
          next if size && sized(out.last, size)

          out << block
        end
      end

      private

      # A screenshot the old page made clickable to download the file is still the
      # screenshot: it goes above the download instead of vanishing into its button.
      def screenshots(labels)
        labels.filter_map do |label|
          inner = label.match(Blocks::ELEMENT)
          next unless inner && inner[1] == '!'

          thumb = inner[3].delete_prefix('<').delete_suffix('>')
          {thumb: thumb, full: nil, alt: inner[2].strip, decoration: false} unless thumb.match?(Blocks::DECORATION)
        end
      end

      def rest_of(chunk) = chunk.sub(/\A[+\s]+/, '').gsub(Blocks::ELEMENT, ' ').gsub(Blocks::EMPHASIS_MARKS, '').strip

      def sized(last, size)
        links = last && (last[:type] == 'download' ? last[:links] : last[:downloads])
        return false unless links&.one? && links.first[:size].nil?

        links.first[:size] = size
      end
    end
  end
end
