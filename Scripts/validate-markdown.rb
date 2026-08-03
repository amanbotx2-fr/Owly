#!/usr/bin/env ruby

# SPDX-License-Identifier: MIT

require "pathname"
require "uri"

repository_root = Pathname.new(ARGV.fetch(0, File.expand_path("..", __dir__))).realpath
markdown_files = [
  *repository_root.glob("*.md"),
  *repository_root.glob(".github/**/*.md"),
  *repository_root.glob("Resources/**/*.md"),
  *repository_root.glob("docs/**/*.md"),
  *repository_root.glob("examples/**/*.md"),
].uniq.sort_by(&:to_s)

errors = []
checked_links = 0

def visible_markdown_lines(path, errors)
  fence = nil
  visible = []

  path.readlines(chomp: true).each_with_index do |line, index|
    line_number = index + 1
    errors << "#{path}:#{line_number}: trailing whitespace" if line.match?(/[ \t]+$/)
    errors << "#{path}:#{line_number}: tab character" if line.include?("\t")

    marker = line.match(/^\s*(`{3,}|~{3,})/)&.[](1)
    if marker
      if fence.nil?
        fence = marker[0]
      elsif marker[0] == fence
        fence = nil
      end
      visible << ""
      next
    end

    visible << (fence.nil? ? line : "")
  end

  errors << "#{path}: unclosed fenced code block" unless fence.nil?
  visible
end

def github_anchors(path)
  counts = Hash.new(0)
  anchors = []
  fence = nil

  path.readlines(chomp: true).each do |line|
    marker = line.match(/^\s*(`{3,}|~{3,})/)&.[](1)
    if marker
      if fence.nil?
        fence = marker[0]
      elsif marker[0] == fence
        fence = nil
      end
      next
    end
    next unless fence.nil?

    heading_match = line.match(/^(\#+)\s+(.+?)\s*#*$/)
    next if heading_match.nil? || heading_match[1].length > 6

    heading = heading_match[2]
    next if heading.nil?

    slug = heading
      .gsub(/<[^>]+>/, "")
      .gsub(/[`*_~]/, "")
      .downcase
      .gsub(/[^\p{L}\p{N}\s_-]/, "")
      .strip
      .gsub(/\s+/, "-")
    occurrence = counts[slug]
    counts[slug] += 1
    anchors << (occurrence.zero? ? slug : "#{slug}-#{occurrence}")
  end

  anchors
end

anchor_cache = {}

markdown_files.each do |file|
  visible_lines = visible_markdown_lines(file, errors)
  previous_heading_level = nil

  visible_lines.each_with_index do |line, index|
    heading = line.match(/^(\#+)\s+\S/)
    heading = nil if heading && heading[1].length > 6
    if heading
      level = heading[1].length
      if previous_heading_level && level > previous_heading_level + 1
        errors << "#{file}:#{index + 1}: heading level jumps from H#{previous_heading_level} to H#{level}"
      end
      previous_heading_level = level
    end

    line.scan(/!?\[[^\]]*\]\(([^)]+)\)/).flatten.each do |raw_target|
      target = raw_target.strip
      if target.start_with?("<") && target.include?(">")
        target = target[1...target.index(">")]
      else
        target = target.split(/\s+\"/, 2).first
      end

      next if target.match?(/\A(?:https?:|mailto:)/)

      path_part, fragment = target.split("#", 2)
      path_part = URI::DEFAULT_PARSER.unescape(path_part.to_s)
      destination = if path_part.empty?
        file
      else
        file.dirname.join(path_part).cleanpath
      end

      checked_links += 1
      unless destination.exist?
        errors << "#{file}:#{index + 1}: missing link target #{target}"
        next
      end

      next if fragment.nil? || fragment.empty? || destination.extname.downcase != ".md"

      decoded_fragment = URI::DEFAULT_PARSER.unescape(fragment).downcase
      anchors = anchor_cache[destination] ||= github_anchors(destination)
      unless anchors.include?(decoded_fragment)
        errors << "#{file}:#{index + 1}: missing heading ##{fragment} in #{destination}"
      end
    end
  end
end

if errors.empty?
  puts "Markdown validation passed: #{markdown_files.length} files, #{checked_links} local links."
else
  warn "Markdown validation failed with #{errors.length} issue(s):"
  errors.sort.each { |error| warn error.sub("#{repository_root}/", "") }
  exit 1
end
