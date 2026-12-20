# frozen_string_literal: true

# Run with bundle exec ruby bin/test_research_map.rb. No HTTP requests.
require "jekyll"
require "tmpdir"
require_relative "../_plugins/research_map"

Dir.mktmpdir do |dir|
  ENV["RESEARCH_MAP_CACHE"] = dir
  site = Struct.new(:root) do
    def in_source_dir(*parts)
      File.join(root, *parts)
    end
  end.new(dir)
  FileUtils.mkdir_p(site.in_source_dir("_bibliography"))
  file = site.in_source_dir("_bibliography", "papers.bib")
  filter = Object.new.extend(ResearchMap)
  filter.instance_variable_set(:@context, Struct.new(:registers).new({ site: site }))
  baseline = { "themes" => %w[A B], "papers" => [["10.1/a", 0], ["10.1/b", 1], ["10.1/c", nil]], "links" => [] }
  # Two distinct citation communities, plus a list-only paper and a new DOI.
  def MapRefresh.fetch(batch)
    raise "simulated outage" if @offline
    raise "list-only record requested" if batch.include?("10.1/c")

    @requests = (@requests || 0) + 1
    batch.to_h { |key| [key, key.end_with?("a", "d", "f") ? %w[W1 W2] : %w[W3 W4]] }
  end
  write = lambda do |keys|
    File.write(file, keys.map do |k|
      "@article{#{k}, title={Example}, year={2026}, doi={10.1/#{k}}}"
    end.join("\n"))
    filter.research_map(baseline)["graph"]
  end
  first = write.call(%w[a b c d e])
  raise unless first[:links].size == 2 && first[:nodes].map { |n| n[:theme] } == [0, 1, 0, 1]
  raise unless first == write.call(%w[a b c d e]) && MapRefresh.instance_variable_get(:@requests) == 1

  updated = write.call(%w[a b c d e f])
  raise unless updated[:links].size == 4 && updated[:nodes].last[:theme] == 0
  MapRefresh.instance_variable_set(:@offline, true)
  raise unless updated == write.call(%w[a b c d e f g])
  raise unless write.call(%w[b c e])[:links] == [[0, 1, 2]]
  puts "Research map checks passed"
end
