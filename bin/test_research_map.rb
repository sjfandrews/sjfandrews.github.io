# frozen_string_literal: true

# Run with bundle exec ruby bin/test_research_map.rb. No HTTP requests.
require "jekyll"
require "tmpdir"
require_relative "../_plugins/research_map"

Dir.mktmpdir do |dir|
  ENV["RESEARCH_MAP_CACHE"] = dir
  ENV.delete("RESEARCH_MAP_PREVIOUS")
  ENV.delete("RESEARCH_MAP_VECTORS")
  ENV.delete("RESEARCH_MAP_LAYOUT")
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
    batch.to_h { |key| [key, key.end_with?("b", "d", "f") ? %w[W1 W2] : %w[W3 W4]] }
  end

  # Supply deterministic vectors without downloading weights in the offline test.
  def ResearchThemes.encode(batch)
    raise "simulated model outage" if @offline

    @batches ||= []
    @batches << batch
    batch.map do |title, _|
      case title
      when /mitochondrial/i then [1, 0]
      when /Global/ then [0, 1]
      else [-1, 0]
      end
    end
  end

  def ResearchThemes.project(rows, grey)
    raise if rows.values.none? { |p| p[:theme] == grey }

    @sizes ||= []
    @sizes << rows.size
    rows.keys.each_with_index.to_h do |doi, i|
      [doi, { "xy" => [rows.size, i], "mobile" => [i, rows.size] }]
    end
  end

  titles = {
    "a" => "Mitochondrial haplogroups and cognitive trajectories",
    "b" => "Causal inference using Mendelian randomization",
    "c" => "Global conferences with online speakers",
    "d" => "Cognitive trajectories and mitochondrial haplogroups",
    "e" => "Global conferences with online speakers",
    "f" => "Unrelated publication",
    "g" => "Mitochondrial DNA"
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
  # The saved layout works without weights. New or edited texts must still trigger inference.
  texts = papers.keys.to_h { |doi| [doi, [titles.fetch(doi.split("/").last), ""]] }
  landscape["snapshot_key"] = ResearchThemes.snapshot_key(texts, papers, 2)
  saved = write.call(%w[a b c])["graph"][:nodes]
  raise unless saved.first[:xy] == [0, 0] && ResearchThemes.instance_variable_get(:@batches).nil?
  changed = texts.merge("10.1/a" => [titles.fetch("a"), "New abstract"])
  raise if ResearchThemes.snapshot_key(changed, papers, 2) == landscape["snapshot_key"]
  first = write.call(%w[a b c e])
  raise unless first["graph"][:nodes].map { |n| n[:key] } == %w[a b c]
  raise unless first["graph"][:nodes][1][:related] == [[2, 0.8, 4, 2]]
  raise unless first == write.call(%w[a b c e]) && MapRefresh.instance_variable_get(:@requests) == 2

  # Two agreeing curated neighbours. Cross-theme links cannot pull the dot away.
  papers["10.1/a"].merge!("xy" => [100, 100], "mobile" => [100, 150])
  papers["10.1/g"] = { "theme" => 0, "xy" => [200, 100], "mobile" => [200, 150], "related" => [] }
  updated = write.call(%w[a b c g d])
  raise unless updated["years"] == [2027, 2026] && MapRefresh.instance_variable_get(:@requests) == 3
  new_node = updated["graph"][:nodes].last
  raise unless new_node[:key] == "d" && new_node[:theme] == 0 && new_node[:estimated]
  raise unless new_node[:xy] == [5, 4] && new_node[:mobile] == [4, 5]
  raise unless first["graph"][:nodes].first[:xy] == [3, 0] && updated["graph"][:nodes].first[:xy] == [5, 0]
  raise unless ResearchThemes.instance_variable_get(:@sizes) == [3, 5]
  raise unless new_node[:related] == [[1, 2, 2, nil]]
  cached = JSON.parse(File.read(File.join(dir, "snapshot.json")))
  raise unless cached.fetch("refs").keys.sort == %w[10.1/a 10.1/b 10.1/c 10.1/d 10.1/g]
  raise if cached.key?("graph")

  # Count distinct shared works once. Break ties by DOI and ignore self and zero overlap.
  refs = { "x" => %w[W1 W1 W2], "z" => %w[W2], "b" => %w[W1 W1], "c" => %w[W2 W1], "q" => %w[W3] }
  links = filter.send(:reference_links, "x", refs)
  raise unless links == [["c", 2, 2, nil], ["b", 1, 1, nil], ["z", 1, 1, nil]]
  raise unless filter.send(:reference_links, "missing", refs).empty?

  MapRefresh.instance_variable_set(:@offline, true)
  batches = ResearchThemes.instance_variable_get(:@batches)
  raise unless batches.map(&:size) == [3, 2] # Identical texts share a vector and unchanged vectors are cached.
  ResearchThemes.instance_variable_set(:@offline, true)
  raise unless updated == write.call(%w[a b c g d])
  # A failed refresh can still use older reference lists, including the pre-cleanup cache.
  cached["graph"] = { "neighbours" => {} }
  cached["fingerprint"] = "older"
  File.write(File.join(dir, "snapshot.json"), JSON.generate(cached))
  raise unless updated == write.call(%w[a b c g d])
  raise unless write.call(%w[a b c g f])["graph"][:nodes].map { |n| n[:key] } == %w[a b c g]
  raise unless write.call(%w[d b])["graph"][:nodes].map { |n| n[:key] } == ["b"]
  # Two votes per theme among the top five. The nearest vote breaks the tie.
  # Including the sixth neighbour would give B a majority.
  vectors = (0..6).to_h do |i|
    angle = i / 10.0
    ["10.1/#{i}", [Math.cos(angle), Math.sin(angle)]]
  end
  seeds = [0, 1, 1, 0, 2, 1].each_with_index.to_h do |theme, i|
    ["10.1/#{i + 1}", { "theme" => theme }]
  end
  raise unless ResearchThemes.assign(vectors, seeds, 3).fetch("10.1/0") == 0
  puts "Research map checks passed"
end
