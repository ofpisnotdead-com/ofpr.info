module Ofpr
  # The site's menu. The sections keep the names the captured page titles give them,
  # except the utilities, which sit under Utilities as Tools beside the patches.
  module Menu
    ITEMS = [
      {label: 'News', path: '/'},
      {label: 'Search', path: '/search'},
      {label: 'Addons', path: '/addons', children: [
        {label: 'Weapons', path: '/addons/weapons'},
        {label: 'Vehicles', path: '/addons/vehicles'},
        {label: 'Units', path: '/addons/units'},
        {label: 'Misc', path: '/addons/misc'},
        {label: 'Boats', path: '/addons/boats'},
        {label: 'Aircrafts', path: '/addons/aircrafts'},
        {label: 'Skins', path: '/addons/skins'},
        {label: 'Islands', path: '/addons/islands'}
      ]},
      {label: 'MODS', path: '/mods'},
      {label: 'Missions', path: '/missions', children: [
        {label: 'SinglePlayer (SP)', path: '/missions/singleplayer-sp'},
        {label: 'MultiPlayer (MP)', path: '/missions/multiplayer-mp'},
        {label: 'Campaigns', path: '/missions/campaigns'},
        {label: 'MissionPacks', path: '/missions/missionpacks'},
        {label: 'Desert Storm - missions', path: '/missions/desert-storm-missions'},
        {label: 'VideoMissions', path: '/missions/videomissions'},
        {label: 'EditorExtra', path: '/missions/editorextra'}
      ]},
      {label: 'Utilities', path: '/resources', children: [
        {label: 'Tools', path: '/utilities'},
        {label: 'Patches', path: '/patches'},
        {label: 'Tutorials', path: '/tutorials'},
        {label: 'Wallpapers', path: '/wallpapers'}
      ]},
      {label: 'Archive', path: '/archive', children: [
        {label: 'Updates', path: '/updates'},
        {label: 'History', path: '/history'},
        {label: 'Rescued sites', path: '/rescued-sites'},
        {label: 'Screen of the Week', path: '/screen-of-the-week'},
        {label: 'Convert', path: '/convert'},
        {label: 'Forum', url: '/_hosted/ofpforum/forum/'}
      ]}
    ].freeze

    # A heading holds no articles of its own; the pages hang under it, and it has a page
    # listing them.
    def self.children_of(path)
      ITEMS.find { |item| item[:path] == path && item[:children] }&.fetch(:children)
    end

    # What leads to a path: the group and the item in it, or the single item when it
    # is not in a group. Empty when the menu does not hold the path at all.
    def self.trail(path)
      ITEMS.each do |item|
        return [item] if item[:path] == path

        child = item[:children]&.find { |each| each[:path] == path }
        return [item, child] if child
      end
      []
    end

    # What the site called a section. Joomla stored `unofaddons/vehicles`, which is
    # where the files sat on its server; the captured page titles say `Vehicles`.
    def self.label(path) = trail(path).last&.fetch(:label)

    def self.holds?(item, path)
      return true if item[:path] == path

      item[:children]&.any? { |child| child[:path] == path } || false
    end
  end
end
