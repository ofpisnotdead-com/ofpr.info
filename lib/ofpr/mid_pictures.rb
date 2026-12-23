module Ofpr
  # Smaller copies of the full pictures shown in place of thumbnails too small to make
  # out, at twice the width they are shown at. `rake assets:mid_pictures` makes them
  # under `ofpgm/_mid` in the mirror, to be uploaded beside the rest, and lists them here.
  module MidPictures
    WIDTH = SmallThumbs::SHOWN_WIDTH * 2
    FILE = File.expand_path('../../db/mid_pictures.txt', __dir__)
    PREFIX = '/ofpgm/_mid/'.freeze

    class << self
      def url(path) = all.include?(path) ? "#{PREFIX}#{path.delete_prefix('/ofpgm/')}" : nil

      def all = @all ||= File.exist?(FILE) ? File.readlines(FILE, chomp: true).to_set : Set.new
    end
  end
end
