#!/usr/bin/env ruby

# SPDX-License-Identifier: MIT

require "json"
require "pathname"

repository_root = Pathname.new(ARGV.fetch(0, File.expand_path("..", __dir__))).realpath
resource_root = repository_root.join("Resources/rules")
rule_files = resource_root.glob("**/*.json").sort_by(&:to_s)
errors = []
identifiers = {}
patterns = {}
pattern_count = 0

rule_files.each do |file|
  relative_file = file.relative_path_from(repository_root).to_s
  begin
    document = JSON.parse(file.read)
  rescue JSON::ParserError => error
    errors << "#{relative_file}: invalid JSON: #{error.message.lines.first.strip}"
    next
  end

  unless document.is_a?(Hash)
    errors << "#{relative_file}: rule document must be a JSON object"
    next
  end

  schema_version = document["schemaVersion"]
  errors << "#{relative_file}: unsupported schemaVersion #{schema_version.inspect}" unless [1, 2].include?(schema_version)

  identifier = document["id"]
  if !identifier.is_a?(String) || identifier.strip.empty?
    errors << "#{relative_file}: missing non-empty rule id"
  elsif identifiers.key?(identifier)
    errors << "#{relative_file}: duplicate rule id #{identifier.inspect}; first declared in #{identifiers[identifier]}"
  else
    identifiers[identifier] = relative_file
  end

  path_patterns = document["pathPatterns"]
  unless path_patterns.is_a?(Array) && !path_patterns.empty? && path_patterns.all? { |pattern| pattern.is_a?(String) && !pattern.empty? }
    errors << "#{relative_file}: pathPatterns must be a non-empty array of strings"
    next
  end

  path_patterns.each do |pattern|
    pattern_count += 1
    if patterns.key?(pattern)
      errors << "#{relative_file}: duplicate path pattern #{pattern.inspect}; first declared in #{patterns[pattern]}"
    else
      patterns[pattern] = relative_file
    end
  end
end

if errors.empty?
  puts "Rule resource validation passed: #{rule_files.length} files, #{identifiers.length} identifiers, #{pattern_count} paths."
else
  warn "Rule resource validation failed with #{errors.length} issue(s):"
  errors.sort.each { |error| warn error }
  exit 1
end
