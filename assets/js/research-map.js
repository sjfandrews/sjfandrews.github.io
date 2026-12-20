(() => {
  const root = document.querySelector(".research-map");
  if (!root) return;
  const { themes, nodes, links } = JSON.parse(root.dataset.graph);
  const plot = root.querySelector(".rm-plot");
  const caption = root.querySelector(".rm-caption");
  const views = root.querySelectorAll(".rm-tools button");
  const groups = themes.map((name, i) => ({
    name, papers: nodes.filter(p => p.theme === i).sort((a, b) => b.year - a.year)
  }));
  for (const paper of nodes) {
    const entry = document.getElementById(paper.key);
    paper.title = entry?.querySelector(".title")?.textContent.trim();
    paper.neighbours = new Map();
  }
  if (!nodes.length || nodes.some(p => !p.title)) return;
  const bands = new Map();
  for (const [i, j, count] of links) {
    const a = nodes[i], b = nodes[j];
    a.neighbours.set(b, count);
    b.neighbours.set(a, count);
    if (a.theme === b.theme) continue;
    const key = [a.theme, b.theme].sort().join(",");
    bands.set(key, (bands.get(key) || 0) + 1);
  }

  const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
  plot.append(svg);
  function draw(tag, attrs, parent = svg) {
    const el = document.createElementNS(svg.namespaceURI, tag);
    for (const [name, value] of Object.entries(attrs)) el.setAttribute(name, value);
    parent.append(el);
    return el;
  }
  function label(x, y, text, theme, align = "middle") {
    draw("text", { x, y, "text-anchor": align, class: "rm-t" + theme }).textContent = text;
  }

  // Place a variable number of papers on concentric rings, with space for touch targets.
  function map(narrow) {
    const width = narrow ? 370 : 800;
    const size = Math.max(1, ...groups.map(g => g.papers.length));
    const rings = Math.ceil((Math.sqrt(12 * size - 3) - 3) / 6);
    const scale = Math.max(1, rings / 2);
    const centres = narrow
      ? [[94,106],[276,106],[276,318],[276,530],[94,530],[94,318]]
      : [[276,118],[524,118],[680,240],[524,362],[276,362],[120,240]];
    svg.setAttribute("viewBox", "0 0 " + width + " " + (narrow ? 638 : 480));
    for (const [pair, count] of bands) {
      const [[x1,y1],[x2,y2]] = pair.split(",").map(i => centres[i]);
      const d = Math.hypot(x2-x1, y2-y1);
      const r = 78 / d;
      draw("line", { x1: x1+(x2-x1)*r, y1: y1+(y2-y1)*r,
        x2: x2+(x1-x2)*r, y2: y2+(y1-y2)*r,
        class: "rm-band", "stroke-width": 1 + Math.sqrt(count) });
    }
    groups.forEach(({name, papers}, i) => {
      const [x,y] = centres[i];
      draw("circle", { cx:x, cy:y, r:78, class:"rm-cloud rm-t"+i });
      const above = i < 2;
      label(x, y + (above ? -91 : 98), name, i);
      // Balance the two outer rings for groups with eight to nineteen papers.
      let start = 0;
      const inner = papers.length > 7 ? Math.max(3, Math.min(6, Math.round((papers.length-1)/3))) : 6;
      for (let ring = 0; start < papers.length; ring++) {
        const count = Math.min(ring === 1 ? inner : ring ? 6 * ring : 1, papers.length - start);
        for (let j = 0; j < count; j++) {
          const angle = 2 * Math.PI * j / count - Math.PI / 2;
          const p = papers[start++];
          p.x = x + 30 * ring * Math.cos(angle) / scale;
          p.y = y + 30 * ring * Math.sin(angle) / scale;
        }
      }
    });
  }

  function timeline(narrow) {
    const years = [...new Set(nodes.map(p => p.year))].sort();
    const cols = narrow ? 10 : 2;
    let top = 12;
    const rows = narrow ? years : groups;
    const step = 26;
    rows.forEach(row => {
      const cells = narrow ? [nodes.filter(p => p.year === row).sort((a,b) => a.theme-b.theme)]
        : years.map(year => row.papers.filter(p => p.year === year));
      const height = Math.max(52, Math.ceil(Math.max(...cells.map(c => c.length)) / cols) * step + 16);
      label(narrow ? 46 : 185, top + height / 2 + 5, narrow ? row : row.name,
        narrow ? "" : groups.indexOf(row), "end");
      cells.forEach((cell, i) => cell.forEach((paper, j) => {
        paper.x = narrow ? 75 + step * (j % cols) : 220 + i * 54 + (cell.length > 1 ? j % 2 * step - 13 : 0);
        paper.y = top + height / 2 + (Math.floor(j / cols) - (Math.ceil(cell.length / cols)-1)/2) * step;
      }));
      top += height;
    });
    if (!narrow) years.forEach((year,i) => label(220 + i * 54, top + 18, year, ""));
    svg.setAttribute("viewBox", "0 0 " + (narrow ? 340 : 206 + years.length * 54) + " " + (top + 30));
  }

  let pinned, lines, time = false;
  function show(p) {
    lines.replaceChildren();
    svg.classList.toggle("rm-active", !!p);
    for (const q of nodes) {
      const count = p?.neighbours.get(q);
      q.dot.classList.toggle("rm-lit", q === p || !!count);
      q.dot.classList.toggle("rm-selected", q === p);
      if (count) draw("line", { x1:p.x, y1:p.y, x2:q.x, y2:q.y,
        class:"rm-link rm-t"+p.theme, "stroke-width":Math.min(4, 0.6 + Math.sqrt(count)/2) }, lines);
    }
    if (!p) {
      caption.textContent = "Select a paper to see its connections and jump to its citation below.";
      return;
    }
    const link = document.createElement("a");
    link.href = "#" + encodeURIComponent(p.key);
    link.textContent = p.title + " ↘";
    caption.replaceChildren(p.year + " · " + themes[p.theme].name +
      (p.inferred ? " · Matched by text" : "") + "  ", link);
  }

  function render() {
    pinned = null;
    svg.replaceChildren();
    const narrow = plot.clientWidth < 610;
    if (time) timeline(narrow); else map(narrow);
    lines = draw("g", { "pointer-events":"none" });
    for (const p of nodes) {
      const dot = p.dot = draw("g", { transform:"translate("+p.x+","+p.y+")",
        class:"rm-dot rm-t"+p.theme, role:"button", tabindex:0,
        "aria-label":p.year+" · "+themes[p.theme].name+" · "+p.title });
      draw("circle", { r:12, fill:"transparent" }, dot);
      draw("circle", { r:8, fill:"currentColor" }, dot);
      dot.onmouseenter = () => { if (!pinned) show(p); };
      dot.onmouseleave = () => show(pinned);
      dot.onfocus = () => { if (pinned !== p) pinned = null; show(p); };
      dot.onblur = () => show(pinned);
      dot.onclick = () => { pinned = pinned === p ? null : p; show(pinned); };
      dot.onkeydown = e => {
        if (e.key === "Enter" || e.key === " ") {
          e.preventDefault();
          pinned = p;
          show(p);
          caption.querySelector("a").focus();
        }
      };
    }
    show(null);
  }
  views.forEach((button,i) => button.onclick = () => {
    time = i === 1;
    views.forEach(b => b.setAttribute("aria-pressed", b === button));
    render();
  });
  root.addEventListener("keydown", e => {
    if (e.key === "Escape") {
      if (pinned) pinned.dot.focus();
      pinned = null;
      show(null);
    }
  });
  root.hidden = false;
  render();
  let narrow = plot.clientWidth < 610;
  new ResizeObserver(() => {
    if (narrow !== (plot.clientWidth < 610)) { narrow = !narrow; render(); }
  }).observe(plot);
})();
