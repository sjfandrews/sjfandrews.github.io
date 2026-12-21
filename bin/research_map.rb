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

  def cluster(refs)
    script = File.join(__dir__, "research_map.R")
    env = {}
    library = File.expand_path("../.bundle/map-r", __dir__)
    env["R_LIBS"] = [library, ENV["R_LIBS"]].compact.join(File::PATH_SEPARATOR) if Dir.exist?(library)
    out, err, status = Open3.capture3(env, "Rscript", "--vanilla", script, stdin_data: JSON.generate(refs))
    raise "R clustering failed: #{err.lines.last}" unless status.success?

    result = JSON.parse(out)
    raise "No shared references" if result.fetch("links").empty?
    # Community IDs are diagnostic. The landscape owns the editorial themes.
    dois = result.fetch("dois")
    communities = result.fetch("active").map { |i| dois.fetch(i) }.zip(result.fetch("groups")).to_h
    neighbours = Hash.new { |h, k| h[k] = {} }
    result.fetch("links").each do |a, b, count|
      neighbours[dois.fetch(a)][dois.fetch(b)] = count
      neighbours[dois.fetch(b)][dois.fetch(a)] = count
    end
    Jekyll.logger.info("Leiden:", "#{communities.values.uniq.size} reference communities at resolution 1.4")
    { "communities" => communities, "neighbours" => neighbours }
  end

  def run(site, entries)
    previous = {}
    dir = ENV.fetch("RESEARCH_MAP_CACHE") { site.in_source_dir(".research-map-cache") }
    path = File.join(dir, "snapshot.json")
    source = File.file?(path) ? path : ENV["RESEARCH_MAP_PREVIOUS"]
    if source && File.file?(source)
      cached = JSON.parse(File.read(source))
      previous = cached if cached.dig("graph", "neighbours").is_a?(Hash)
    end
    inputs = [site.in_source_dir("_bibliography/papers.bib"), __FILE__, File.join(__dir__, "research_map.R")]
    fingerprint = Digest::SHA256.hexdigest(inputs.map { |file| File.read(file) }.join)
    if previous["fingerprint"] == fingerprint
      Jekyll.logger.info("Research map:", "Reusing cached OpenAlex graph")
      return previous.fetch("graph")
    end

    keys = entries.map { |e| doi(e[:doi]) }.grep(%r{\A10\.\d+/[^|\s,]+\z}).uniq.sort
    fresh = keys.each_slice(20).each_with_object({}) { |batch, all| all.merge!(fetch(batch)) }
    old = previous.fetch("refs", {})
    refs = keys.to_h { |key| [key, fresh[key].to_a.empty? ? old.fetch(key, []) : fresh[key]] }
    raise "No indexed references returned" if fresh.values.all?(&:empty?)
    known = keys.select { |key| !old[key].to_a.empty? }
    raise "Incomplete OpenAlex response" if known.count { |k| fresh[k].to_a.empty? } > known.size * 0.1
    missing = keys.select { |k| refs[k].empty? }
    Jekyll.logger.warn("Research map:", "No references for #{missing.join(', ')}") unless missing.empty?

    graph = cluster(refs)
    FileUtils.mkdir_p(dir)
    Tempfile.create("snapshot", dir) do |file|
      file.write(JSON.generate({ fingerprint: fingerprint, refs: refs, graph: graph }))
      file.close
      File.rename(file.path, path)
    end
    Jekyll.logger.info("Research map:", "#{keys.size - missing.size}/#{keys.size} reference lists")
    graph
  rescue StandardError => e
    message = e.message.gsub(/api_key=[^& ]+/, "api_key=[redacted]")
    Jekyll.logger.warn("Research map:", "#{message}. Using last available graph.")
    previous.fetch("graph", {})
  end
end
