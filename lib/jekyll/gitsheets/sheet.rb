# frozen_string_literal: true

module Jekyll
  module Gitsheets
    # One sheet declared by a `.gitsheets/<name>.toml` file in the site's
    # source directory.
    class Sheet
      CONFIG_DIR = ".gitsheets"
      FORMAT_EXTENSIONS = { "markdown" => ".md", "mdx" => ".mdx" }.freeze

      attr_reader :name, :config_path, :config

      # All sheets in the site's source directory, sorted by name.
      def self.all(site)
        Dir.glob(File.join(site.source, CONFIG_DIR, "*.toml")).map { |path| new(path) }
      end

      def initialize(config_path)
        @config_path = config_path
        @name = File.basename(config_path, ".toml")
        @config = (Tomlrb.load_file(config_path) || {}).fetch("gitsheet", {})
      rescue Tomlrb::ParseError => e
        raise Error, "#{config_path}: invalid TOML: #{e.message}"
      end

      # The record directory, relative to the site source, with no leading
      # "./" or trailing "/".
      def root
        @root ||= config.fetch("root", ".").to_s.sub(%r{\A(\./)+}, "").chomp("/").then { |r| r.empty? ? "." : r }
      end

      def format
        config.dig("format", "type") || "toml"
      end

      # Markdown and MDX sheets store records as files with TOML front matter.
      def markdown?
        FORMAT_EXTENSIONS.key?(format)
      end

      def extension
        FORMAT_EXTENSIONS.fetch(format, ".toml")
      end

      # The record field that holds the file body.
      def body_field
        config.dig("format", "body")
      end

      def schema
        config["schema"]
      end

      def contracts
        Array(config["implements"])
      end

      # The Jekyll collection this sheet's root names, or nil. A root of
      # `_datasets` (inside the site's collections_dir, if it sets one)
      # names the collection `datasets`.
      def collection_label(site)
        relative = root
        collections_dir = site.config["collections_dir"].to_s.sub(%r{\A(\./)+}, "").chomp("/")
        unless collections_dir.empty?
          prefix = "#{collections_dir}/"
          return unless relative.start_with?(prefix)

          relative = relative.delete_prefix(prefix)
        end
        match = %r{\A_([^/]+)\z}.match(relative)
        match && match[1]
      end

      # The markdown sheet whose root holds the file at `path` (absolute),
      # or nil. Sheet configs are read once per site and cached until the
      # site resets.
      def self.for_path(site, path)
        @cache ||= {}
        sheets = (@cache[site] ||= all(site).select(&:markdown?))
        sheets.find { |sheet| sheet.record_path?(site, path) }
      end

      def self.reset(site)
        @cache&.delete(site)
      end

      # True when `path` (absolute) is one of this sheet's record files.
      def record_path?(site, path)
        base = root == "." ? site.source : File.join(site.source, root)
        path.start_with?("#{base}/") && path.end_with?(extension)
      end

      # Paths of this sheet's record files, absolute and sorted.
      def record_paths(site)
        base = root == "." ? site.source : File.join(site.source, root)
        Dir.glob(File.join(base, "**", "*#{extension}"))
      end
    end
  end
end
