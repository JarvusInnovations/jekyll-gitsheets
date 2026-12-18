# frozen_string_literal: true

require "date"
require "time"
require "tomlrb"

module Jekyll
  module Gitsheets
    # Raised when a file opens with +++ but its TOML front matter does not parse.
    class FrontMatterError < Error; end

    # Reads TOML front matter between +++ lines, the way gitsheets writes
    # markdown records and Hugo writes pages:
    #
    #     +++
    #     title = "Bus shelters"
    #     +++
    #
    #     Body text.
    module FrontMatter
      OPENER = /\A\+\+\+[ \t]*\r?\n/
      BLOCK = /\A\+\+\+[ \t]*\r?\n(.*?)^\+\+\+[ \t]*\r?$\n?/m

      module_function

      # True when the text starts with a +++ line.
      def header?(text)
        OPENER.match?(text)
      end

      # True when the file's first line is +++.
      def file_header?(path)
        File.open(path, "rb", &:readline).match?(OPENER)
      rescue EOFError
        false
      end

      # Returns [raw_data, body] when text starts with TOML front matter, else
      # nil. raw_data holds tomlrb's own values (including its local date and
      # time classes); body is everything after the closing +++ line, exactly
      # as Jekyll leaves the body after YAML front matter.
      def split(text)
        match = BLOCK.match(text) or return
        [parse(match[1]), match.post_match]
      end

      # The body as gitsheets reads it into the sheet's body field: the
      # blank line gitsheets writes after the closing +++ (up to two
      # newlines) and the file's final newline are framing, not text.
      def record_body(body)
        body.delete_prefix("\n").delete_prefix("\n").delete_suffix("\n")
      end

      def parse(toml)
        Tomlrb.parse(toml)
      rescue Tomlrb::ParseError => e
        raise FrontMatterError, "invalid TOML front matter: #{e.message}"
      end

      # Values for Jekyll and Liquid. Liquid's date filter knows Ruby's Date
      # and Time but not tomlrb's local date classes, so convert those. A
      # local date-time (no offset) is read as UTC, the same way YAML reads a
      # timestamp without a zone. A bare local time stays a string.
      def liquid_safe(value)
        case value
        when Hash then value.transform_values { |v| liquid_safe(v) }
        when Array then value.map { |v| liquid_safe(v) }
        when Tomlrb::LocalDate then Date.parse(value.to_s)
        when Tomlrb::LocalDateTime then value.to_time
        when Tomlrb::LocalTime then value.to_s
        else value
        end
      end

      # Values for JSON Schema. JSON has no date type, so every TOML date or
      # time becomes its ISO 8601 string.
      def json_safe(value)
        case value
        when Hash then value.transform_values { |v| json_safe(v) }
        when Array then value.map { |v| json_safe(v) }
        when Tomlrb::LocalDate, Tomlrb::LocalDateTime, Tomlrb::LocalTime then value.to_s
        when Time, Date then value.iso8601
        else value
        end
      end
    end
  end
end
