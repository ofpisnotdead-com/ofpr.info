module Ofpr
  # The pictures of a body as the templates print them.
  module Pictures
    # The picture a listing shows: the card's screenshot, or the first thumbnail that
    # is not one of the site's own separators.
    def first_picture(article)
      blocks(article).each do |block|
        shot = block['type'] == 'card' ? block['picture'] : shown_pictures(block['pictures']).first
        return shot if shot
      end
      nil
    end

    # The archive's own stand-in for a picture it never had.
    def missing_picture?(shot) = shot.nil? || shot['thumb'].to_s.match?(%r{/NoAvail\.jpg\z}i)

    def picture_size(path, width: nil)
      measured_width, measured_height = PictureSizes.of(path)
      return '' unless measured_width&.positive?

      width ||= measured_width
      %( width="#{width}" height="#{(measured_height * width.to_f / measured_width).round}")
    end

    # The picture is the only content of the link around it, so it has to name it.
    def picture_alt(shot) = shot['alt'].to_s.empty? ? 'Picture' : shot['alt']

    def shown_pictures(pictures) = (pictures || []).reject { |shot| shot['decoration'] }
  end
end
