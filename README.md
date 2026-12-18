# jekyll-gitsheets

A Jekyll plugin that lets a site use a [gitsheets](https://github.com/JarvusInnovations/gitsheets) sheet as a Jekyll collection, with no conversion step.

gitsheets stores each record as a markdown file with TOML front matter between `+++` lines. Jekyll only reads YAML front matter between `---` lines. This plugin teaches Jekyll to read both, and can check every record against the sheet's JSON Schema when the site builds.

## Quick start

Add the plugin to your `Gemfile`. It is not on RubyGems yet, so install it from GitHub:

```ruby
group :jekyll_plugins do
  gem "jekyll-gitsheets", git: "https://github.com/JarvusInnovations/jekyll-gitsheets", branch: "develop"
end
```

Write records with `+++` front matter, for example `_datasets/bus-stops.md`:

```markdown
+++
slug = "bus-stops"
title = "Bus stops"
+++

Every bus stop in the region.
```

Declare the sheet in `.gitsheets/datasets.toml`, with `root` set to the collection's directory:

```toml
[gitsheet]
root = "_datasets"
path = "${{ slug }}"

[gitsheet.format]
type = "markdown"
body = "body"
```

Declare the collection in `_config.yml` as usual (`collections: { datasets: { output: true } }`) and build. The record's fields are `page.title`, `page.slug` and so on, exactly as if they were YAML.

## What it does

### TOML front matter

Collection documents, pages and layouts can open with `+++` TOML front matter instead of `---` YAML front matter. Files with YAML front matter are read exactly as before, so a site can mix the two.

- TOML values become the document's data, so layouts, `defaults`, permalinks and Liquid work unchanged.
- TOML dates become Ruby `Date` and `Time` values, so `{{ page.modified | date: "%B %-d, %Y" }}` works. A date-time without an offset is read as UTC, the same way YAML reads one. A bare time such as `07:45:00` stays a string.
- Bad TOML behaves like bad YAML: Jekyll logs it and carries on, or fails the build when `strict_front_matter: true` is set.

### How a sheet maps to a collection

A sheet maps to a collection when it is a markdown sheet (`[gitsheet.format] type = "markdown"`) and its `root` is the collection's directory: `root = "_datasets"` is the `datasets` collection. If the site sets `collections_dir`, the root includes it (`root = "my_collections/_datasets"`).

The plugin reads `.gitsheets/*.toml` from the site's source directory. The sheet's `root` is relative to that directory, so keep `.gitsheets/` next to `_config.yml`.

### The body field

The body field (`body = "body"` above) names the record field gitsheets keeps as the markdown after the front matter. The plugin gives each record of a markdown sheet that field too, with the value gitsheets itself reads: the body without the blank line after the closing `+++` and without the file's final newline. A sheet with `body = "notes"` gives its records `page.notes`, so templates read every field of the record the same way, wherever gitsheets stores it. If the front matter also sets that field, the body wins.

The body is still the document's content as well, so `{{ content }}` and `page.excerpt` work as on any Jekyll page. When layouts render the body field and nothing else should show the body, set `content: false` (below).

This is automatic because the sheet's config already says which field the body is, and it only adds a field. A site that lists every field of a page (a JSON dump of `page`, say) will see the new one.

### Configuration

None of these is set by default.

```yaml
gitsheets:
  validate: true      # check records against each sheet's schema
  collections: auto   # register a collection for each undeclared sheet
  content: false      # the body is only the sheet's body field; each record's content is empty
```

**`validate: true`** checks every record of every markdown sheet against the sheet's inline `[gitsheet.schema]` after Jekyll reads the site. Records that fail stop the build with one line per problem:

```text
Gitsheets: _datasets/bad.md: title: is required
Gitsheets: _datasets/bad.md: slug: string at `/slug` does not match pattern: ^[a-z0-9-]+$
```

The record checked is the one gitsheets itself would read: the front matter plus the body under the body field, with TOML dates as ISO 8601 strings. A schema without `$schema` is checked as draft-07, the default of the validator gitsheets uses. Every `.md` file under the sheet's root is checked, so a file with YAML front matter there is reported too.

**`collections: auto`** registers a collection for each markdown sheet whose root is a `_<name>` directory the site has not declared. A collection registered this way has Jekyll's defaults, so its documents are readable as `site.<name>` but are not written as pages. To give it output or permalinks, declare it in `collections:`; a declared collection is left alone.

**`content: false`** makes the body only the sheet's body field: each record's content is empty, so `{{ content }}` renders nothing and `page.excerpt` is empty. Use it when layouts render the body field (`page.notes`) and the body should not appear a second time, for example in a description meta tag built from the excerpt.

## Limits

- **It patches Jekyll's file reading.** Jekyll has no extension point for front matter formats (see [jekyll/jekyll#9516](https://github.com/jekyll/jekyll/issues/9516)), so the plugin prepends small modules to `Jekyll::Utils.has_yaml_header?`, `Jekyll::Document#read_content` and `Jekyll::Convertible#read_yaml`. Each calls Jekyll's own method first and only acts on files that start with `+++`. A future Jekyll release that changes those methods could break it; CI tests Jekyll 4.3 and 4.4.
- **Inline schemas only.** A `$ref` to a schema file is reported as an error. gitsheets 2.16 does not resolve file `$ref`s either ([gitsheets#391](https://github.com/JarvusInnovations/gitsheets/issues/391)).
- **Contracts are not checked.** A sheet's `implements = [...]` contracts are skipped with a warning; only `[gitsheet.schema]` is checked.
- **Markdown sheets only.** Sheets stored as plain `.toml` files are not read as collections or validated.
- **No path check.** The plugin does not check that a record's file path matches the sheet's `path` template. Use the gitsheets CLI for that.

## Why

Keeping records as gitsheets files means the files in git are the source of truth. There is no export step to forget and no second copy to fall out of date.

gitsheets writes canonical TOML with sorted keys, so changing one field is a one-line diff, and reviewers see exactly what changed in a record.

The schema travels with the data in `.gitsheets/<sheet>.toml`. gitsheets checks it on every write, and this plugin can check it on every build, so a hand-edited record that breaks the schema fails the build instead of reaching the site.

The plugin was built for [JKAN](https://github.com/timwis/jkan) catalogs such as [opendataphilly-jkan](https://github.com/opendataphilly/opendataphilly-jkan), where a 462-record dataset catalog stored as gitsheets records builds the same site, byte for byte, as its YAML original.

## Development

Ruby 3.2 or newer.

```bash
bundle install
bundle exec rspec      # specs
bundle exec rubocop    # lint
```

To test against a specific Jekyll version, point Bundler at one of the gemfiles:

```bash
BUNDLE_GEMFILE=gemfiles/jekyll-4.3.gemfile bundle install
BUNDLE_GEMFILE=gemfiles/jekyll-4.3.gemfile bundle exec rspec
```

## Releasing

Releases are not set up yet. The gem is not published to RubyGems; install it from GitHub as shown above.

## License

[Apache License 2.0](LICENSE), the same as gitsheets.
