# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "net/http"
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

  def write_cache(path, data)
    dir = File.dirname(path)
    FileUtils.mkdir_p(dir)
    Tempfile.create("research-map", dir) do |file|
      file.write(JSON.generate(data))
      file.close
      File.rename(file.path, path)
    end
  end

  def run(site, entries)
    old = {}
    dir = ENV.fetch("RESEARCH_MAP_CACHE") { site.in_source_dir(".research-map-cache") }
    path = File.join(dir, "snapshot.json")
    source = File.file?(path) ? path : ENV["RESEARCH_MAP_PREVIOUS"]
    if source && File.file?(source)
      cached = JSON.parse(File.read(source))
      old = cached["refs"] if cached["refs"].is_a?(Hash)
    end
    inputs = [site.in_source_dir("_bibliography/papers.bib"), __FILE__]
    fingerprint = Digest::SHA256.hexdigest(inputs.map { |file| File.read(file) }.join)
    if cached && cached["fingerprint"] == fingerprint && !old.empty?
      Jekyll.logger.info("Research map:", "Reusing cached OpenAlex references")
      return old
    end

    keys = entries.map { |e| doi(e[:doi]) }.grep(%r{\A10\.\d+/[^|\s,]+\z}).uniq.sort
    fresh = keys.each_slice(20).each_with_object({}) { |batch, all| all.merge!(fetch(batch)) }
    refs = keys.to_h { |key| [key, fresh[key].to_a.empty? ? old.fetch(key, []) : fresh[key]] }
    raise "No indexed references returned" if fresh.values.all?(&:empty?)
    known = keys.select { |key| !old[key].to_a.empty? }
    raise "Incomplete OpenAlex response" if known.count { |k| fresh[k].to_a.empty? } > known.size * 0.1
    missing = keys.select { |k| refs[k].empty? }
    Jekyll.logger.warn("Research map:", "No references for #{missing.join(', ')}") unless missing.empty?

    write_cache(path, fingerprint: fingerprint, refs: refs)
    Jekyll.logger.info("Research map:", "#{keys.size - missing.size}/#{keys.size} reference lists")
    refs
  rescue StandardError => e
    message = e.message.gsub(/api_key=[^& ]+/, "api_key=[redacted]")
    Jekyll.logger.warn("Research map:", "#{message}. Using last available references.")
    old
  end
end
