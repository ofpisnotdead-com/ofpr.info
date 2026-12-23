# ofpr.info

Serves the ofpr.info archive - Operation Flashpoint news, addons and missions from 2001
to 2019 - at the urls the site served them at. Sinatra, Sequel and PostgreSQL, with ERB
templates and one stylesheet served as they are.

The content is extracted from a static capture of the original site on every
`rake mirror:import`, so anything changed in the database is lost at the next import.
Repairs belong in `lib/ofpr/extractor.rb` or `lib/ofpr/links.rb`.

## Dependencies

- Ruby 4.0.9
- Docker, with compose available (it runs PostgreSQL)

## Run locally

```bash
bin/setup
bin/dev
```

Open http://localhost:9292

`bin/setup` seeds `db/seed.json`, which holds enough articles to cover the news river and
every section, so development needs neither the capture nor a full import.

The sites once hosted under `ofp.gamepark.cz/_hosted` answer at `/_hosted/<site>/`, from
their rebuilt files. `db/hosted/<site>.tsv` says where each old address leads. The files are in the site's folder under `HOSTED_BASE`, or wherever
`HOSTED_<SITE>` says: a url, or a local directory.

```bash
HOSTED_BASE=/path/to/hosted/out HOSTED_OFPMM=/path/to/ofpmm/out bin/dev
```

## Run tests

```bash
bin/run rake check   # rubocop and rspec
bin/run rspec        # the specs alone
bin/lighthouse       # Lighthouse on a running bin/dev, ten kinds of page
```

`bin/lighthouse [base-url] [path ...]` lists every accessibility, best practices and SEO
audit a page fails, and the performance ones once that score drops below 95. It passes
two on purpose: `image-size-responsive`, because the archive's thumbnails are the small
files the old site had and sharper ones do not exist, and `is-crawlable` on search, which
`robots.txt` keeps out of the index. The pictures in a body take their size from
`db/picture_sizes.tsv`; `rake assets:picture_sizes` rebuilds it after an import, and
`rake assets:mid_pictures` rebuilds the smaller copies shown where a thumbnail is too
small to make out, under `ofpgm/_mid` in the mirror, for upload to the file server.

## More

`rake -T` lists the rest: importing the capture, rebuilding the seed, and the checks on
the markdown port and the listings.
