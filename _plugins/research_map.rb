# frozen_string_literal: true

require "bibtex"
require_relative "../bin/research_map"

module ResearchMap
  def research_map(landscape)
    site = @context.registers[:site]
    path = site.in_source_dir("_bibliography", "papers.bib")
    entries = BibTeX.open(path).entries.values.select { |e| e[:year].to_s.match?(/\A\d{4}\z/) }
    years = entries.map { |entry| entry[:year].to_s.to_i }.uniq.sort.reverse
    themes = landscape.fetch("themes")
    papers = landscape.fetch("papers")
    graph = MapRefresh.run(site, entries)

    # Only curated research themes can seed new papers. The last category is grey.
    seeds = entries.group_by { |e| papers.dig(MapRefresh.doi(e[:doi]), "theme") }
    seeds.delete(nil)
    seeds.delete(themes.length - 1)
    seeds.transform_values! { |group| group.map { |entry| map_terms(entry) } }

    nodes = entries.filter_map do |entry|
      doi = MapRefresh.doi(entry[:doi])
      position = papers[doi]
      node = { key: entry.key.to_s, doi: doi, year: entry[:year].to_s.to_i }
      if position
        node.merge(theme: position.fetch("theme"), xy: position.fetch("xy"),
                   mobile: position.fetch("mobile"), related: position.fetch("related"))
      else
        theme = infer_theme(map_terms(entry), seeds)
        status = theme ? "estimated in #{themes[theme]}" : "list only"
        Jekyll.logger.warn("Research map:", "#{entry.key} is #{status}. Review the landscape snapshot.")
        next unless theme

        node.merge(theme: theme)
      end
    end

    # Resolve DOI links only after list-only and removed records have been dropped.
    index = nodes.each_with_index.to_h { |node, i| [node[:doi], i] }
    nodes.each do |node|
      doi = node.delete(:doi)
      links = node[:related] || reference_links(graph.dig("neighbours", doi) || {})
      node[:related] = links.filter_map do |target, score, shared, cited|
        [index[target], score, shared, cited] if index.key?(target)
      end.take(5)
    end
    { "years" => years, "graph" => { themes: themes, nodes: nodes } }
  end

  private

  def reference_links(neighbours)
    neighbours.sort_by { |doi, count| [-count, doi] }.map { |doi, count| [doi, count, count, nil] }
  end

  def map_terms(entry)
    text = [entry[:title], entry[:abstract]].join(" ").downcase
    text.scan(/[[:alnum:]]{4,}/).reject do |word|
      %w[with from that this were have their these between study studies results using among more than
         disease alzheimer dementia risk genetic associated associations association].include?(word)
    end.uniq
  end

  def infer_theme(terms, seeds)
    scores = seeds.map do |theme, group|
      matches = group.map do |other|
        common = (terms & other).size
        common < 4 ? 0.0 : common / Math.sqrt(terms.size * other.size)
      end
      [matches.max(3).sum / 3, theme]
    end.sort.reverse
    best, second = scores
    best.last if best && best.first >= 0.12 && best.first - (second&.first || 0) >= 0.02
  end
end

Liquid::Template.register_filter(ResearchMap)
