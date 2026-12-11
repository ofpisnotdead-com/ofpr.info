module Ofpr
  # Hrefs an editor typed without their scheme, `/www.host/...`, or with a stray `<br>`
  # or backslashes in them. Every browser read them as paths on the old site, where none
  # of them led anywhere.
  module TypedLinks
    HREF = /(href=")([^"]*)(")/i
    TYPED_HOST = %r{\A/+(?=www\.)}i
    STRAY_LEAD = %r{\A/?(?:<br\s*/?>|%3Cbr%3E)+(?=https?://)}i

    def self.repair(html)
      html.gsub(HREF) do
        match = Regexp.last_match
        url = match[2].sub(TYPED_HOST, 'http://').sub(STRAY_LEAD, '')
        url = url.tr('\\', '/') if url.match?(%r{\Ahttps?://}i)
        "#{match[1]}#{url}#{match[3]}"
      end
    end
  end
end
