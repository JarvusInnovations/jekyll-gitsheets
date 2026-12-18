# frozen_string_literal: true

require "jekyll"
require_relative "gitsheets/version"

module Jekyll
  # Use gitsheets sheets (records stored as markdown with TOML front matter)
  # as Jekyll collections. See README.md.
  module Gitsheets
    class Error < StandardError; end

    # A key from the site's `gitsheets:` config block, or nil.
    def self.setting(site, key)
      settings = site.config["gitsheets"]
      settings.is_a?(Hash) ? settings[key] : nil
    end
  end
end

require_relative "gitsheets/front_matter"
require_relative "gitsheets/patches"
require_relative "gitsheets/sheet"
require_relative "gitsheets/collections"
require_relative "gitsheets/validator"

Jekyll::Gitsheets::Patches.apply!

Jekyll::Hooks.register :site, :after_reset do |site|
  Jekyll::Gitsheets::Sheet.reset(site)
  Jekyll::Gitsheets::Collections.register(site)
end

Jekyll::Hooks.register :site, :post_read do |site|
  Jekyll::Gitsheets::Validator.run(site)
end
