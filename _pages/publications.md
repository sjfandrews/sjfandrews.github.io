---
layout: page
permalink: /publications/
title: publications
description: Peer-reviewed publications and scholarly contributions
nav: true
nav_order: 2
---
{% assign research = site.data.research_landscape | research_map %}
<link rel="stylesheet" href="{{ '/assets/css/research-map.css' | relative_url }}">
<section class="research-map" hidden aria-label="Explore my research" data-graph="{{ research.graph | jsonify | escape }}">
  <div class="rm-tools">
    <span>Research landscape</span>
    <label><input class="rm-contours" type="checkbox" checked> Contours</label>
  </div>
  <div class="rm-plot"></div>
  <label class="rm-years">Published through <input type="range" step="1"><output></output></label>
  <div class="rm-caption" aria-live="polite"></div>
  <details>
    <summary>How the map works</summary>
    <p>Each dot represents a publication. Nearby papers tend to discuss similar ideas. The map uses <a href="https://huggingface.co/allenai/specter3-large">SPECTER3-Large</a> to compare titles and available abstracts, following the <a href="https://github.com/resci-org/sciscinet_v2_specter3">SciSciNet-v2 embedding workflow</a>. A technique called t-SNE places the papers on the map, with a small extra pull between papers in the same theme.</p>
    <p>Colours show seven research themes. Leiden community detection identified groups of similar papers. The theme names summarise their titles and abstracts. Contours show where papers in each theme concentrate.</p>
    <p>The five most similar papers help predict the theme of a new publication. The map then updates the positions of all papers.</p>
    <p>Curves connect up to five related papers. The ranking combines shared references (60%) and co-citations (40%) from OpenAlex, giving more weight to shared references when citations are sparse. Papers without a curated ranking use shared references when available.</p>
    <p>The slider filters the publication list and highlights papers published through the selected year. The underlying map stays fixed. Use the arrow keys to move between papers, Enter to select and Escape to clear. Select a paper’s theme to filter the list.</p>
    <p>The design draws on <a href="https://github.com/TutteInstitute/datamapplot">DataMapPlot</a> and <a href="https://github.com/xuyiqing/research-map">Yiqing Xu’s research map</a>.</p>
  </details>
</section>
<script defer src="{{ '/assets/js/research-map.js' | relative_url }}"></script>

<div class="publications" id="publication-list">

{%- for y in research.years %}
  <h2 class="year">{{y}}</h2>
  {% bibliography -f papers -q @*[year={{y}}]* %}
{% endfor %}

</div>
