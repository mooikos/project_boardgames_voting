# frozen_string_literal: true

require "rexml/document"
require_relative "types"

module BoardgamesVoting
  module Bgg
    class Parser
      def parse_search(xml)
        document = parse_document(xml)
        document.elements.to_a("items/item").filter_map { |item| build_search_hit(item) }
      end

      def parse_thing(xml)
        document = parse_document(xml)
        item = document.elements["items/item"]
        return nil unless item

        build_game_details(item)
      end

      private

      def parse_document(xml)
        REXML::Document.new(xml.to_s)
      rescue REXML::ParseException => e
        raise ParseError, "Could not parse BGG XML: #{e.message}"
      end

      def build_search_hit(item)
        bgg_id = parse_integer(attribute_value(item, "id"))
        name = extract_primary_name(item)
        return nil unless bgg_id && name

        year_published = parse_integer(attribute_value(item.elements["yearpublished"], "value"))
        SearchHit.new(bgg_id:, name:, year_published:)
      end

      def build_game_details(item)
        bgg_id = parse_integer(attribute_value(item, "id"))
        name = extract_primary_name(item)
        return nil unless bgg_id && name

        GameDetails.new(
          bgg_id:,
          name:,
          thumbnail_url: extract_text(item, "thumbnail"),
          image_url: extract_text(item, "image")
        )
      end

      def extract_primary_name(item)
        element = item.elements['name[@type="primary"]'] || item.elements["name"]
        normalize_text(attribute_value(element, "value"))
      end

      def extract_text(item, tag_name)
        element = item.elements[tag_name]
        return nil unless element

        normalize_text(element.text)
      end

      def attribute_value(element, key)
        return nil unless element

        element.attributes[key]
      end

      def normalize_text(value)
        stripped = value.to_s.strip
        if stripped.empty?
          nil
        else
          stripped
        end
      end

      def parse_integer(value)
        Integer(value.to_s, 10)
      rescue ArgumentError
        nil
      end
    end
  end
end
