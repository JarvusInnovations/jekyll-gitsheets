# frozen_string_literal: true

module Jekyll
  module Gitsheets
    # Jekyll has no extension point for front matter formats
    # (https://github.com/jekyll/jekyll/issues/9516), so these modules are
    # prepended to the three places Jekyll reads front matter. Files with
    # YAML front matter take Jekyll's own path unchanged: each patch calls
    # super first and only acts when the file starts with +++.
    module Patches
      # Jekyll treats a file as a page or document (rather than a static file
      # to copy) only when its first line is ---. Accept +++ too.
      module HeaderCheck
        def has_yaml_header?(file) # rubocop:disable Naming/PredicatePrefix -- Jekyll's name
          super || FrontMatter.file_header?(file)
        end
      end

      # Collection documents. An error raised here goes through Jekyll's own
      # Document#handle_read_error, so it is logged and fails the build only
      # under `strict_front_matter: true`, the same as bad YAML.
      #
      # A record of a markdown sheet also gets its body as the sheet's body
      # field ([gitsheet.format] body), the value gitsheets itself reads, so
      # templates see every field of the record. With
      # `gitsheets: { content: false }` the body is that field only and the
      # document's content is empty.
      module DocumentReader
        private

        def read_content(**opts)
          super
          return unless FrontMatter.header?(content)

          data, body = FrontMatter.split(content)
          return unless data

          data = FrontMatter.liquid_safe(data)
          sheet = Sheet.for_path(site, path)
          if sheet&.body_field
            data[sheet.body_field] = FrontMatter.record_body(body)
            body = "" if Gitsheets.setting(site, "content") == false
          end
          self.content = body
          merge_data!(data, source: "TOML front matter")
        end
      end

      # Pages and layouts. Mirrors Convertible#read_yaml's error handling:
      # warn, and raise only under `strict_front_matter: true`.
      module ConvertibleReader
        def read_yaml(base, name, opts = {})
          super
          return data unless content && FrontMatter.header?(content)

          filename = @path || site.in_source_dir(base, name)
          begin
            parsed, body = FrontMatter.split(content)
          rescue FrontMatterError => e
            Jekyll.logger.warn "TOML Exception reading #{filename}: #{e.message}"
            raise e if site.config["strict_front_matter"]

            return data
          end
          return data unless parsed

          self.content = body
          self.data = FrontMatter.liquid_safe(parsed)
          validate_data! filename
          validate_permalink! filename
          data
        end
      end

      def self.apply!
        return if @applied

        Jekyll::Utils.singleton_class.prepend(HeaderCheck)
        Jekyll::Document.prepend(DocumentReader)
        Jekyll::Convertible.prepend(ConvertibleReader)
        @applied = true
      end
    end
  end
end
