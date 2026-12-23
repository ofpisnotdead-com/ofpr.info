require_relative 'lib/ofpr/app'

# The fonts never change at a path, unlike the stylesheet.
use Rack::Static, urls: %w[/fonts], root: File.expand_path('public', __dir__),
  header_rules: [[:all, {'cache-control' => 'public, max-age=31536000, immutable'}]]
run Ofpr::App
