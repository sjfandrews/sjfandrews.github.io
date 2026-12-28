# frozen_string_literal: true

require "open3"
require_relative "research_map"

module ResearchThemes
  module_function

  def encode(batch)
    # Keep model weights local and out of the site and the reference cache.
    env = { "HF_HUB_CACHE" => ENV.fetch("HF_HUB_CACHE", File.expand_path("../.bundle/specter3", __dir__)) }
    out, err, status = Open3.capture3(env, "uv", "run", "--script", File.join(__dir__, "specter3.py"),
                                      stdin_data: JSON.generate(batch))
    raise "SPECTER3-Large failed: #{err.lines.last}" unless status.success?

    vectors = JSON.parse(out)
    raise "Invalid SPECTER3-Large output" unless vectors.size == batch.size && vectors.all? { |v| v.size == 2560 }

    vectors
  end

  def embeddings(site, texts)
    dir = ENV.fetch("RESEARCH_MAP_CACHE") { site.in_source_dir(".research-map-cache") }
    path = ENV.fetch("RESEARCH_MAP_VECTORS", File.join(dir, "specter3.json"))
    version = Digest::SHA256.file(File.join(__dir__, "specter3.py")).hexdigest
    keys = texts.transform_values { |text| Digest::SHA256.hexdigest(version + JSON.generate(text)) }
    cache = File.file?(path) ? JSON.parse(File.read(path)) : {}
    pending = keys.invert.reject { |key, _| cache.key?(key) }
    unless pending.empty?
      Jekyll.logger.info("SPECTER3-Large:", "Encoding #{pending.size} titles and available abstracts")
      batch = pending.values.map { |doi| texts.fetch(doi) }
      cache.merge!(pending.keys.zip(encode(batch)).to_h)
      MapRefresh.write_cache(path, cache.slice(*keys.values))
    end
    keys.transform_values { |key| cache.fetch(key) }
  end

  def assign(vectors, curated, grey)
    themes = curated.transform_values { |p| p.fetch("theme") }
    seeds = themes.reject { |_, theme| theme == grey }.keys.sort
    (vectors.keys - themes.keys).each do |doi|
      target = vectors.fetch(doi)
      # Vote in the original vector space, before adding any theme information.
      nearest = seeds.min_by(5) do |key|
        v = vectors.fetch(key)
        -target.each_index.sum { |i| target[i] * v[i] }
      end
      winner, votes = themes.values_at(*nearest).tally.max_by { |_, count| count }
      themes[doi] = winner if votes && votes >= 2
    end
    themes
  end

  def project(rows, grey)
    script = File.join(__dir__, "research_layout.py")
    env = { "OMP_NUM_THREADS" => "1", "OPENBLAS_NUM_THREADS" => "1" }
    out, err, status = Open3.capture3(env, "uv", "run", "--script", script,
                                      stdin_data: JSON.generate(papers: rows, grey: grey))
    raise "Projection failed: #{err.lines.last}" unless status.success?

    layout = JSON.parse(out)
    raise "Incomplete projection" unless layout.keys.sort == rows.keys.sort

    layout
  end

  def snapshot_key(texts, curated, grey)
    themes = curated.transform_values { |paper| paper.fetch("theme") }
    Digest::SHA256.hexdigest(JSON.generate([texts.sort, themes.sort, grey]))
  end

  def layout(site, entries, papers, grey, snapshot = nil)
    current = entries.to_h { |entry| [MapRefresh.doi(entry[:doi]), entry] }
    curated = papers.slice(*current.keys)
    texts = current.transform_values do |e|
      [e[:title], e[:abstract]].map { |field| field.to_s.delete("{}").split.join(" ") }
    end
    texts.delete_if { |doi, (title, _)| doi.empty? || title.empty? }
    return curated if texts.size < 3 || curated.empty?
    # Normal builds can serve the reviewed projection without downloading model weights.
    return curated if snapshot == snapshot_key(texts, curated, grey)

    dir = ENV.fetch("RESEARCH_MAP_CACHE") { site.in_source_dir(".research-map-cache") }
    path = ENV.fetch("RESEARCH_MAP_LAYOUT", File.join(dir, "layout.json"))
    scripts = [__FILE__, File.join(__dir__, "specter3.py"), File.join(__dir__, "research_layout.py")]
    version = scripts.map { |f| Digest::SHA256.file(f).hexdigest }
    reference = curated.transform_values { |p| p.slice("theme", "xy") }
    key = Digest::SHA256.hexdigest(JSON.generate([texts.sort, reference.sort, grey, version]))
    if File.file?(path)
      cache = JSON.parse(File.read(path))
      return cache.fetch("positions") if cache["key"] == key
    end

    vectors = embeddings(site, texts)
    themes = assign(vectors, reference.slice(*vectors.keys), grey)
    return curated if themes.size < 3

    rows = themes.to_h do |doi, theme|
      [doi, { theme: theme, xy: reference.dig(doi, "xy"), vector: vectors.fetch(doi) }]
    end
    positions = project(rows, grey)
    positions.each { |doi, point| point["theme"] = themes.fetch(doi) }
    MapRefresh.write_cache(path, key: key, positions: positions)
    Jekyll.logger.info("Research map:", "Reprojected #{positions.size} papers with SPECTER3-Large and t-SNE")
    positions
  rescue StandardError => e
    Jekyll.logger.warn("Research map:", "#{e.message}. Using curated positions. New papers remain in the list only.")
    curated
  end
end
