---
layout: page
permalink: /publications/
title: publications
description: Peer-reviewed publications and scholarly contributions
nav: true
nav_order: 2
---
{% assign research = site.data.research_map | research_map %}
<link rel="stylesheet" href="{{ '/assets/css/research-map.css' | relative_url }}">
<section class="research-map" hidden aria-label="Explore my research" data-graph="{{ research.graph | jsonify | escape }}">
  <div class="rm-tools">
    <span>Explore my research</span>
    <div role="group" aria-label="View">
      <button type="button" aria-pressed="true">Map</button>
      <button type="button" aria-pressed="false">Timeline</button>
    </div>
  </div>
  <div class="rm-plot"></div>
  <div class="rm-caption" aria-live="polite"></div>
  <details>
    <summary>How the map works</summary>
    <p>Each dot represents a paper. Select a theme to browse its papers or a dot to see up to three papers with the most references in common. Follow the selected title to its full citation. Use the arrow keys to move between dots, Enter to select and Escape to clear. Wider bands represent more pairs of papers that share sources across themes.</p>
    <p>The six theme names reflect paper titles and OpenAlex topics. The groups come from a Leiden analysis of shared references, adjusted for reference list length. When the bibliography changes, the map updates using OpenAlex references. Papers without shared references may be matched by title and abstract. The full list includes work outside these themes.</p>
    <p>Inspired by <a href="https://github.com/xuyiqing/research-map">Yiqing Xu’s research map</a>.</p>
  </details>
</section>
<script defer src="{{ '/assets/js/research-map.js' | relative_url }}"></script>

<div class="publications">

{%- for y in research.years %}
  <h2 class="year">{{y}}</h2>
  {% bibliography -f papers -q @*[year={{y}}]* %}
{% endfor %}

</div>
