require 'date'

module Ofpr
  # The old site's Screen of the Week, from its own rows in `db/screens_of_the_week.tsv`.
  # The first 46 were posted in bulk, so they carry no date of their own.
  module ScreensOfTheWeek
    FILE = File.expand_path('../../db/screens_of_the_week.tsv', __dir__)

    Screen = Struct.new(:number, :posted_on, :by, :posted_by, :picture, :thumbnail)

    def self.all
      @all ||= File.readlines(FILE, chomp: true).drop(1).map do |line|
        number, posted_on, by, posted_by, picture, thumbnail = line.split("\t", -1)
        posted_on = posted_on.empty? ? nil : Date.iso8601(posted_on)
        Screen.new(number.to_i, posted_on, by.empty? ? nil : by, posted_by, picture, thumbnail)
      end
    end
  end
end
