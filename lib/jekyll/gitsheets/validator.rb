# frozen_string_literal: true

require "json_schemer"

module Jekyll
  module Gitsheets
    # Raised when records fail their sheet's schema. A FatalException, so
    # `jekyll build` stops with a non-zero exit.
    class ValidationError < Jekyll::Errors::FatalException; end

    # With `gitsheets: { validate: true }`, checks every record of every
    # markdown sheet against the sheet's inline JSON Schema after Jekyll
    # reads the site, and fails the build listing `file: field: message`.
    #
    # A record is what gitsheets itself would read: the TOML front matter
    # plus the body under the sheet's body field, with TOML dates as ISO
    # 8601 strings.
    class Validator
      class UnsupportedRef < Error; end

      # gitsheets validates with ajv, whose default dialect is draft-07.
      DEFAULT_META_SCHEMA = "http://json-schema.org/draft-07/schema#"

      def self.run(site)
        return unless Gitsheets.setting(site, "validate") == true

        issues = Sheet.all(site).select(&:markdown?).flat_map { |sheet| new(site, sheet).issues }
        return if issues.empty?

        issues.each { |line| Jekyll.logger.error "Gitsheets:", line }
        count = issues.length
        raise ValidationError, "#{count} gitsheets schema #{count == 1 ? "error" : "errors"}; see above"
      end

      attr_reader :site, :sheet

      def initialize(site, sheet)
        @site = site
        @sheet = sheet
      end

      # One "file: field: message" string per problem.
      def issues
        return [] unless sheet.schema

        warn_about_contracts
        sheet.record_paths(site).flat_map { |path| record_issues(path) }.uniq
      end

      private

      def record_issues(path)
        file = relative(path)
        record = read_record(path)
        schemer.validate(record).flat_map { |error| format_error(file, error) }
      rescue FrontMatterError => e
        ["#{file}: (front matter): #{e.message}"]
      rescue UnsupportedRef => e
        ["#{relative(sheet.config_path)}: (schema): #{e.message}"]
      end

      def read_record(path)
        text = File.read(path, encoding: "bom|utf-8")
        raise FrontMatterError, "no TOML front matter (expected a +++ line first)" unless FrontMatter.header?(text)

        data, body = FrontMatter.split(text)
        raise FrontMatterError, "no closing +++ line" unless data

        record = FrontMatter.json_safe(data)
        record[sheet.body_field] = record_body(body) if sheet.body_field
        record
      end

      # gitsheets drops up to two leading newlines and one trailing newline
      # from the body.
      def record_body(body)
        body = body.delete_prefix("\n").delete_prefix("\n")
        body.delete_suffix("\n")
      end

      def format_error(file, error)
        if error["type"] == "required" && error.dig("details", "missing_keys")
          prefix = field_name(error["data_pointer"])
          return error["details"]["missing_keys"].map do |key|
            "#{file}: #{[prefix, key].compact.join(".")}: is required"
          end
        end

        ["#{file}: #{field_name(error["data_pointer"]) || "(record)"}: #{error["error"]}"]
      end

      def field_name(pointer)
        return if pointer.nil? || pointer.empty?

        pointer.delete_prefix("/").split("/").map { |part| part.gsub("~1", "/").gsub("~0", "~") }.join(".")
      end

      def schemer
        @schemer ||= JSONSchemer.schema(
          sheet.schema,
          meta_schema: sheet.schema["$schema"] || DEFAULT_META_SCHEMA,
          ref_resolver: method(:refuse_ref)
        )
      end

      # Only inline schemas are supported. gitsheets 2.16 does not resolve a
      # schema `$ref` to a file either:
      # https://github.com/JarvusInnovations/gitsheets/issues/391
      def refuse_ref(uri)
        raise UnsupportedRef,
              "$ref to #{uri} is not supported; inline the schema in [gitsheet.schema] " \
              "(see https://github.com/JarvusInnovations/gitsheets/issues/391)"
      end

      def warn_about_contracts
        return if sheet.contracts.empty?

        Jekyll.logger.warn "Gitsheets:",
                           "sheet '#{sheet.name}' implements #{sheet.contracts.join(", ")}; " \
                           "contracts are not checked, only [gitsheet.schema]"
      end

      def relative(path)
        path.delete_prefix("#{site.source}/")
      end
    end
  end
end
