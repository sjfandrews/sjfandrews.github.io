# frozen_string_literal: true

# Run with bundle exec ruby bin/test_research_map.rb. No HTTP requests.
require "jekyll"
require "tmpdir"
require_relative "../_plugins/research_map"

Dir.mktmpdir do |dir|
  ENV["RESEARCH_MAP_CACHE"] = dir
  ENV.delete("RESEARCH_MAP_PREVIOUS")
  site = Struct.new(:root) do
    def in_source_dir(*parts)
      File.join(root, *parts)
    end
  end.new(dir)
  FileUtils.mkdir_p(site.in_source_dir("_bibliography"))
  file = site.in_source_dir("_bibliography", "papers.bib")
  filter = Object.new.extend(ResearchMap)
  filter.instance_variable_set(:@context, Struct.new(:registers).new({ site: site }))

  def MapRefresh.fetch(batch)
    raise "simulated outage" if @offline

    @requests = (@requests || 0) + 1
    batch.to_h { |key| [key, key.end_with?("a", "d", "f") ? %w[W1 W2] : %w[W3 W4]] }
  end

  titles = {
    "a" => "Mitochondrial haplogroups and cognitive trajectories",
    "b" => "Causal inference using Mendelian randomization",
    "c" => "Global conferences with online speakers",
    "d" => "Cognitive trajectories and mitochondrial haplogroups",
    "e" => "Global conferences with online speakers",
    "f" => "Unrelated publication"
  }
  papers = %w[a b c].each_with_index.to_h do |key, i|
    ["10.1/#{key}", { "theme" => i, "xy" => [i, i], "mobile" => [i, i], "related" => [] }]
  end
  papers["10.1/b"]["related"] = [["10.1/c", 0.8, 4, 2], ["10.1/missing", 0.2, 1, 0]]
  landscape = { "themes" => %w[A B Other], "papers" => papers }
  write = lambda do |keys|
    File.write(file, keys.map do |key|
      year = key == "d" ? 2027 : 2026
      "@article{#{key}, title={#{titles.fetch(key)}}, year={#{year}}, doi={10.1/#{key}}}"
    end.join("\n"))
    filter.research_map(landscape)
  end

  # No cache or network. The curated points survive and absent targets drop out.
  MapRefresh.instance_variable_set(:@offline, true)
  cold = write.call(%w[b a])["graph"][:nodes]
  raise unless cold.map { |n| n[:theme] } == [1, 0] && cold.first[:related].empty?

  MapRefresh.instance_variable_set(:@offline, false)
  first = write.call(%w[a b c e])
  raise unless first["graph"][:nodes].map { |n| n[:key] } == %w[a b c]
  raise unless first["graph"][:nodes][1][:related] == [[2, 0.8, 4, 2]]
  raise unless first == write.call(%w[a b c e]) && MapRefresh.instance_variable_get(:@requests) == 1

  # New year, strong text match and reference-only links for an uncurated paper.
  updated = write.call(%w[a b c d e])
  raise unless updated["years"] == [2027, 2026] && MapRefresh.instance_variable_get(:@requests) == 2
  new_node = updated["graph"][:nodes].last
  raise unless new_node[:key] == "d" && new_node[:theme] == 0 && !new_node.key?(:xy)
  raise unless new_node[:related] == [[0, 2, 2, nil]]
  cached = JSON.parse(File.read(File.join(dir, "snapshot.json")))
  raise unless cached.dig("graph", "communities").keys.sort == %w[10.1/a 10.1/b 10.1/c 10.1/d 10.1/e]

  MapRefresh.instance_variable_set(:@offline, true)
  raise unless updated == write.call(%w[a b c d e f])
  raise unless write.call(%w[d b])["graph"][:nodes].map { |n| n[:key] } == ["b"]
  puts "Research map checks passed"
end
