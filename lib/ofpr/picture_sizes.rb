module Ofpr
  # The width and height of every gallery and card picture, measured from the mirror by
  # `rake assets:picture_sizes`, so a page reserves their room before they load.
  module PictureSizes
    FILE = File.expand_path('../../db/picture_sizes.tsv', __dir__)

    class << self
      def of(path) = all[path]

      def all
        @all ||= File.exist?(FILE) ? File.readlines(FILE, chomp: true).to_h { |line| entry(line) } : {}
      end

      private

      def entry(line)
        path, width, height = line.split("\t")
        [path, [width.to_i, height.to_i]]
      end
    end
  end
end
