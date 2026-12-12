# frozen_string_literal: true

require "refinements/hash"

module Metapath
  # Parses path metadata.
  class Parser
    using Refinements::Hash

    PATTERN = /
      (?<dot>\.*?)              # Dot capture group.
      (?:                       # Start non-capture group.
      (?<position>[0-9]+)       # Position capture group, numbers only.
      -                         # Dash.
      )?                        # End non-capture group and make it optional.
      (?<name>[[:word:]-]+)     # Name capture group, required.
      (?:                       # Non-capture group start.
      \+                        # Plus.
      (?<meta>[[:word:]\-,=]+)  # Meta capture group, required.
      )?                        # End non-capture group and make it optional.
    /x

    SPACERS = {dash: ["-", " - "], underscore: ["_", " "]}.freeze
    DELIMITERS = {array: ",", hash: "="}.freeze

    def initialize pattern: PATTERN, spacers: SPACERS, delimiters: DELIMITERS
      @pattern = pattern
      @spacers = spacers
      @delimiters = delimiters
    end

    def call path
      dot, position, name, meta = path.to_s
                                      .match(pattern)
                                      .named_captures
                                      .values_at "dot", "position", "name", "meta"

      {name: "#{dot}#{name}", label: parse_label(name), position:, **parse_metadata(meta)}.compress
    end

    private

    attr_reader :pattern, :spacers, :delimiters

    def instance_variables_to_inspect = []

    def parse_label value
      value.delete_prefix(".").gsub(*spacers.fetch(:dash)).tr(*spacers.fetch(:underscore))
    end

    def parse_metadata value
      return {} unless value

      value.split(delimiters.fetch(:array))
           .each
           .with_object({tags: [], attributes: {}}) { |item, all| add_metadata item, all }
    end

    def add_metadata item, bag
      if item.include? hash_delimiter
        key, value = item.split hash_delimiter
        bag[:attributes][key] = value
      else
        bag[:tags].append item
      end
    end

    def hash_delimiter
      @hash_delimiter ||= delimiters.fetch :hash
    end
  end
end
