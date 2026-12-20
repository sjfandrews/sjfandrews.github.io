# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "net/http"
require "open3"
require "tempfile"

module MapRefresh
  module_function

  def doi(value)
    value.to_s.downcase.strip.sub(%r{\Ahttps?://(?:dx\.)?doi\.org/}, "")
  end

  def fetch(batch)
    uri = URI("https://api.openalex.org/works")
    params = { filter: "doi:#{batch.join('|')}", select: "doi,referenced_works", per_page: 100 }
    params[:api_key] = ENV["OPENALEX_API_KEY"] unless ENV["OPENALEX_API_KEY"].to_s.empty?
    uri.query = URI.encode_www_form(params)
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 15) do |http|
      http.max_retries = 0
      http.get(uri.request_uri)
    end
    raise "OpenAlex HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body).fetch("results").each_with_object({}) do |work, result|
      key = doi(work["doi"])
      next unless batch.include?(key)

      result[key] = work.fetch("referenced_works").filter_map { |url| url[%r{/(W\d+)\z}, 1] }.uniq
    end
  end

  def cluster(refs, baseline)
    script = File.join(__dir__, "research_map.R")
    env = {}
    library = File.expand_path("../.bundle/map-r", __dir__)
    env["R_LIBS"] = [library, ENV["R_LIBS"]].compact.join(File::PATH_SEPARATOR) if Dir.exist?(library)
    out, err, status = Open3.capture3(env, "Rscript", "--vanilla", script, stdin_data: JSON.generate(refs))
    raise "R clustering failed: #{err.lines.last}" unless status.success?

    result = JSON.parse(out)
    raise "No shared references" if result.fetch("links").empty?
    seeds = baseline.fetch("papers").to_h
    papers = result.fetch("dois").map { |key| [key, seeds[key]] }
    # Leiden IDs are arbitrary. Recover the established names by overlap.
    clusters = result.fetch("active").zip(result.fetch("groups")).group_by(&:last)
    clusters.each_value do |pairs|
      votes = pairs.filter_map { |i, _| seeds[papers[i].first] }.tally
      winner = votes.max_by { |_, n| n }&.first
      pairs.each { |i, _| papers[i][1] = winner } if winner
    end
    # A merged or split cluster must not make an established theme disappear.
    represented = papers.filter_map { |key, _| seeds[key] }.uniq
    if (represented - papers.map(&:last)).any?
      Jekyll.logger.warn("Research map:", "Theme overlap ambiguous. Keeping established labels for known papers.")
      papers.each { |row| row[1] = seeds[row.first] if seeds[row.first] }
    end
    Jekyll.logger.info("Leiden:", "#{clusters.size} communities at resolution 1.4")
    { "papers" => papers, "links" => result.fetch("links"), "themes" => baseline.fetch("themes") }
  end

  def run(site, entries, baseline)
    dir = ENV.fetch("RESEARCH_MAP_CACHE") { site.in_source_dir(".research-map-cache") }
    path = File.join(dir, "snapshot.json")
    source = File.file?(path) ? path : ENV["RESEARCH_MAP_PREVIOUS"]
    previous = source && File.file?(source) ? JSON.parse(File.read(source)) : {}
    previous = {} unless previous.is_a?(Hash) && previous["graph"].is_a?(Hash)
    inputs = [site.in_source_dir("_bibliography/papers.bib"), __FILE__, File.join(__dir__, "research_map.R")]
    fingerprint = Digest::SHA256.hexdigest(inputs.map { |file| File.read(file) }.join + JSON.generate(baseline))
    if previous["fingerprint"] == fingerprint
      Jekyll.logger.info("Research map:", "Reusing cached OpenAlex graph")
      return previous.fetch("graph")
    end

    excluded = baseline["papers"].filter_map { |key, theme| key unless theme }
    keys = entries.map { |e| doi(e[:doi]) }.grep(%r{\A10\.\d+/[^|\s,]+\z}).uniq.sort - excluded
    fresh = keys.each_slice(20).each_with_object({}) { |batch, all| all.merge!(fetch(batch)) }
    old = previous.fetch("refs", {})
    refs = keys.to_h { |key| [key, fresh[key].to_a.empty? ? old.fetch(key, []) : fresh[key]] }
    raise "No indexed references returned" if fresh.values.all?(&:empty?)
    known = baseline["papers"].map(&:first) & keys
    raise "Incomplete OpenAlex response" if known.count { |k| refs[k].empty? } > known.size * 0.1
    missing = keys.select { |k| refs[k].empty? }
    Jekyll.logger.warn("Research map:", "No references for #{missing.join(', ')}") unless missing.empty?

    graph = cluster(refs, baseline)
    prior = (previous["graph"] || baseline)["papers"].to_h
    graph["papers"].each do |key, theme|
      next unless theme && prior[key] != theme
      Jekyll.logger.info("Research map:", "#{key} → #{graph['themes'][theme]}")
    end
    FileUtils.mkdir_p(dir)
    Tempfile.create("snapshot", dir) do |file|
      file.write(JSON.generate({ fingerprint: fingerprint, refs: refs, graph: graph }))
      file.close
      File.rename(file.path, path)
    end
    Jekyll.logger.info("Research map:", "#{graph['papers'].size}/#{keys.size} reference lists, #{graph['links'].size} links")
    graph
  rescue StandardError => e
    message = e.message.gsub(/api_key=[^& ]+/, "api_key=[redacted]")
    Jekyll.logger.warn("Research map:", "#{message}. Using last available graph.")
    previous.is_a?(Hash) && previous["graph"].is_a?(Hash) ? previous["graph"] : baseline
  end
end
