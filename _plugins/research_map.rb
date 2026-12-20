# frozen_string_literal: true

require "bibtex"
require_relative "../bin/research_map"

module ResearchMap
  # Keep Scholar's list and the interactive views on the same bibliography.
  def research_map(data)
    site = @context.registers[:site]
    path = site.in_source_dir("_bibliography", "papers.bib")
    entries = BibTeX.open(path).entries.values.select { |e| e[:year].to_s.match?(/\A\d{4}\z/) }
    excluded = data["papers"].filter_map { |doi, theme| doi unless theme }
    data = MapRefresh.run(site, entries, data)
    # DOI rows are stable IDs for the cached OpenAlex graph. A null theme means list only.
    index = data["papers"].each_with_index.to_h { |(doi, _), i| [doi, i] }
    records = entries.map do |e|
      doi = MapRefresh.doi(e[:doi])
      id = index[doi]
      { key: e.key.to_s, year: e[:year].to_s.to_i, id: id, excluded: excluded.include?(doi), theme: id && data["papers"][id][1],
        terms: map_terms(e) }
    end
    seeds = records.select { |p| p[:theme] }
    records.each do |p|
      next if p[:theme] || p[:excluded]

      p[:theme] = infer_theme(p, seeds)
      p[:inferred] = true
    end
    nodes = records.select { |p| p[:theme] }.map { |p| p.except(:terms, :excluded) }
    ids = nodes.each_with_index.filter_map { |p, i| [p[:id], i] if p[:id] }.to_h
    links = data["links"].filter_map do |a, b, count|
      [ids[a], ids[b], count] if ids[a] && ids[b]
    end
    { "years" => records.map { |p| p[:year] }.uniq.sort.reverse,
      "graph" => { themes: data["themes"], nodes: nodes, links: links } }
  end

  private

  def map_terms(entry)
    text = [entry[:title], entry[:abstract]].join(" ").downcase
    text.scan(/[[:alnum:]]{4,}/).reject do |word|
      %w[with from that this were have their these between study studies results using among more than
         disease alzheimer dementia risk genetic associated associations association].include?(word)
    end.uniq
  end

  # Papers without indexed references never create links or become seeds for further matches.
  def infer_theme(paper, seeds)
    terms = paper[:terms]
    scores = seeds.group_by { |p| p[:theme] }.map do |theme, group|
      matches = group.map do |p|
        common = (terms & p[:terms]).size
        common < 4 ? 0.0 : common / Math.sqrt(terms.size * p[:terms].size)
      end
      [matches.max(3).sum / 3, theme]
    end.sort.reverse
    best, second = scores
    best.last if best && best.first >= 0.12 && best.first - (second&.first || 0) >= 0.02
  end
end

Liquid::Template.register_filter(ResearchMap)
