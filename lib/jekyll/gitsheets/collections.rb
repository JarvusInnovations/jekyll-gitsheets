# frozen_string_literal: true

module Jekyll
  module Gitsheets
    # With `gitsheets: { collections: auto }`, registers a Jekyll collection
    # for each markdown sheet whose root is a collection directory (such as
    # `_datasets`) that the site has not declared itself. A collection
    # registered this way has Jekyll's defaults (`output: false`); declare
    # it in `collections:` to set output or permalinks.
    module Collections
      module_function

      def register(site)
        return unless Gitsheets.setting(site, "collections").to_s == "auto"

        Sheet.all(site).each do |sheet|
          next unless sheet.markdown?

          label = sheet.collection_label(site)
          next if label.nil? || site.collections.key?(label)

          site.collections[label] = Jekyll::Collection.new(site, label)
          Jekyll.logger.debug "Gitsheets:", "registered collection '#{label}' for sheet '#{sheet.name}'"
        end
      end
    end
  end
end
