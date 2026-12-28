# frozen_string_literal: true

require "bibtex"
require_relative "../bin/research_themes"

module ResearchMap
  def research_map(landscape)
    site = @context.registers[:site]
    path = site.in_source_dir("_bibliography", "papers.bib")
    entries = BibTeX.open(path).entries.values.select { |e| e[:year].to_s.match?(/\A\d{4}\z/) }
    years = entries.map { |entry| entry[:year].to_s.to_i }.uniq.sort.reverse
    themes = landscape.fetch("themes")
    papers = landscape.fetch("papers")
    refs = MapRefresh.run(site, entries)

    positions = ResearchThemes.layout(site, entries, papers, themes.length - 1, landscape["snapshot_key"])
    nodes = entries.filter_map do |entry|
      doi = MapRefresh.doi(entry[:doi])
      position = positions[doi]
      unless papers.key?(doi)
        status = position ? "estimated in #{themes[position.fetch('theme')]} by SPECTER3-Large" : "list only"
        Jekyll.logger.warn("Research map:", "#{entry.key} is #{status}. Review the landscape snapshot.")
      end
      next unless position

      { key: entry.key.to_s, doi: doi, year: entry[:year].to_s.to_i, estimated: !papers.key?(doi),
        theme: position.fetch("theme"),
        xy: position.fetch("xy"), mobile: position.fetch("mobile"), related: papers.dig(doi, "related") }
    end

    # Resolve DOI links only after list-only and removed records have been dropped.
    index = nodes.each_with_index.to_h { |node, i| [node[:doi], i] }
    refs = refs.slice(*index.keys)
    nodes.each do |node|
      doi = node.delete(:doi)
      links = node[:related] || reference_links(doi, refs)
      node[:related] = links.filter_map do |target, score, shared, cited|
        [index[target], score, shared, cited] if index.key?(target)
      end.take(5)
    end
    { "years" => years, "graph" => { themes: themes, nodes: nodes } }
  end

  private

  # Only papers without a reviewed ranking need bibliographic coupling.
  def reference_links(doi, refs)
    cited = refs[doi]
    return [] if cited.nil? || cited.empty?

    links = refs.filter_map do |target, works|
      next if target == doi

      shared = (cited & works).size
      [target, shared, shared, nil] if shared.positive?
    end
    links.sort_by { |target, count| [-count, target] }
  end
end

Liquid::Template.register_filter(ResearchMap)
