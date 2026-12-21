(() => {
  const root = document.querySelector(".research-map");
  if (!root) return;
  const { themes, nodes } = JSON.parse(root.dataset.graph);
  const plot = root.querySelector(".rm-plot");
  const caption = root.querySelector(".rm-caption");
  const slider = root.querySelector(".rm-years input");
  const period = root.querySelector("output");
  const contours = root.querySelector(".rm-contours");
  const groups = themes.map((name, i) => ({
    name, papers: nodes.filter(p => p.theme === i).sort((a, b) => b.year - a.year)
  }));
  for (const paper of nodes) {
    const entry = document.getElementById(paper.key);
    paper.title = entry?.querySelector(".title")?.textContent.trim();
    paper.related = paper.related.map(([i, ...data]) => [nodes[i], ...data]);
  }
  if (!nodes.length || nodes.some(p => !p.title)) return;

  const years = [...document.querySelectorAll(".publications h2.year")];
  const bibliography = years.map(year => [year, [...year.nextElementSibling.children]]);
  const entries = new Map(nodes.map(p => [document.getElementById(p.key).closest("li"), p]));
  const dates = years.map(h => Number(h.textContent.trim()));
  slider.min = Math.min(...dates);
  slider.max = Math.max(...dates);
  slider.value = slider.max;
  function filterList() {
    let total = 0;
    for (const [heading, items] of bibliography) {
      for (const li of items) {
        li.hidden = Number(heading.textContent.trim()) > +slider.value ||
          (theme !== null && entries.get(li)?.theme !== theme);
        if (!li.hidden) total++;
      }
      const empty = items.every(li => li.hidden);
      heading.hidden = empty;
      heading.nextElementSibling.hidden = empty;
    }
    period.textContent = slider.value + " · " + total + (total === 1 ? " work" : " works");
  }
  const tip = document.createElement("div");
  tip.className = "rm-tip";
  tip.hidden = true;
  tip.setAttribute("aria-hidden", "true");
  plot.append(tip);
  const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
  plot.append(svg);
  function draw(tag, attrs, parent = svg) {
    const el = document.createElementNS(svg.namespaceURI, tag);
    for (const [name, value] of Object.entries(attrs)) el.setAttribute(name, value);
    parent.append(el);
    return el;
  }
  // Trace density contours for each theme in plot coordinates. The field is
  // recomputed after collision adjustment, so it follows the visible points.
  function terrain(papers, index, width, height, bandwidth) {
    const step = 3, cols = Math.ceil(width / step), rows = Math.ceil(height / step);
    const grid = new Float32Array((cols + 1) * (rows + 1));
    for (const { x, y } of papers) {
      const reach = bandwidth * 3;
      for (let j = Math.max(0, Math.floor((y-reach)/step)); j <= Math.min(rows,(y+reach)/step); j++) {
        for (let i = Math.max(0, Math.floor((x-reach)/step)); i <= Math.min(cols,(x+reach)/step); i++) {
          const d2 = (x-i*step)**2 + (y-j*step)**2;
          grid[j*(cols+1)+i] += Math.exp(-d2 / (2*bandwidth**2));
        }
      }
    }
    const layer = draw("g", {class:"rm-terrain rm-t"+index});
    groups[index].layer = layer;
    // Identify each shared edge by its starting vertex and orientation.
    // Rounded coordinates can coincide at a corner and break a contour.
    const stride = cols + 1;
    const pairs = [
      [], [0,3], [1,0], [1,3], [2,1], [0,3,2,1], [2,0], [2,3],
      [3,2], [0,2], [1,0,3,2], [1,2], [3,1], [0,1], [3,0], []
    ];
    for (const level of [.38, .68, 1.02, 1.39, 1.8, 2.24, 2.72, 3.25, 3.84]) {
      const next = new Map();
      const pointAt = edge => {
        const vertical = edge % 2;
        const a = Math.floor(edge / 2);
        const b = a + (vertical ? stride : 1);
        const t = (level - grid[a]) / (grid[b] - grid[a]);
        const x = a % stride + (vertical ? 0 : t);
        const y = Math.floor(a / stride) + (vertical ? t : 0);
        return (x * step).toFixed(2) + "," + (y * step).toFixed(2);
      };
      for (let j=0; j<rows; j++) for (let i=0; i<cols; i++) {
        const a=j*(cols+1)+i, b=a+1, c=b+cols+1, d=c-1;
        const mask=(grid[a]>=level?1:0)|(grid[b]>=level?2:0)|(grid[c]>=level?4:0)|(grid[d]>=level?8:0);
        if (!mask || mask===15) continue;
        // Top, right, bottom, left. Even IDs are horizontal, odd IDs vertical.
        const edges = [2*a, 2*b+1, 2*d, 2*a+1];
        const segments = pairs[mask];
        for (let k = 0; k < segments.length; k += 2) {
          next.set(edges[segments[k]], edges[segments[k+1]]);
        }
      }
      let path = "";
      while (next.size) {
        const first = next.keys().next().value;
        let edge = first;
        path += "M" + pointAt(first);
        while (next.has(edge)) {
          const following = next.get(edge);
          next.delete(edge);
          edge = following;
          if (edge !== first) path += "L" + pointAt(edge);
        }
        if (edge === first) path += "Z";
      }
      if (path) draw("path",{d:path,"fill-rule":"evenodd"},layer);
    }
  }

  function landscape(narrow) {
    const w = narrow ? 440 : 1000, h = narrow ? 786 : 612;
    svg.setAttribute("viewBox", "0 0 "+w+" "+h);
    const coords = p => narrow ? p.mobile : p.xy;
    for (const p of nodes) {
      const anchors = p.related.map(([q]) => q).filter(coords);
      const peers = anchors.length ? anchors : groups[p.theme].papers.filter(coords);
      [p.x, p.y] = coords(p) || [0,1].map(k => peers.length
        ? peers.reduce((s,q) => s + coords(q)[k], 0) / peers.length
        : [w/2,h/2][k]);
    }
    const gap=narrow?29:27;
    for (let pass=0;pass<35;pass++) {
      for (let i=0;i<nodes.length;i++) for(let j=0;j<i;j++) {
        const a=nodes[i], b=nodes[j], dx=a.x-b.x, dy=a.y-b.y;
        if (a.xy && b.xy) continue;
        const distance=Math.hypot(dx,dy);
        if(distance>=gap) continue;
        const shift=(gap-distance)/2;
        const mx=distance?shift*dx/distance:shift, my=distance?shift*dy/distance:0;
        if (!a.xy) { a.x+=mx; a.y+=my; }
        if (!b.xy) { b.x-=mx; b.y-=my; }
      }
      for (const p of nodes) {
        p.x=Math.min(w-18,Math.max(18,p.x));
        p.y=Math.min(h-18,Math.max(18,p.y));
      }
    }
    // The final category holds grey dots without contours.
    groups.slice(0,-1).forEach((g,i) => terrain(g.papers,i,w,h,narrow?21:28));
  }

  // Anchor labels in the open spaces of the two curated projections.
  function labelThemes(narrow) {
    const anchors = narrow
      ? [[304,485], [335,290], [85,219], [151,688], [354,637], [312,45], [116,477], [130,124], [88,684]]
      : [[401,320], [648,419], [625,39], [204,298], [275,573], [835,498], [458,147], [730,155], [215,70]];
    const short = narrow
      ? ["AD genetics", "Ancestry", "Causal inference", "Mitochondria", "Multi-omics",
        "Cognitive aging", "Resilience", "Risk & prevention", "COVID-19"]
      : {0:"AD genetics", 1:"Ancestry & diversity", 4:"Multi-omics"};
    const {width, height} = svg.viewBox.baseVal;
    const placed = [];
    anchors.forEach(([x,y],i) => {
      const g = groups[i];
      if (!g?.papers.length) return;
      const label = g.label = draw("text", {x, y, "text-anchor":"middle", role:"button",
        tabindex:0, class:"rm-label rm-t"+i, "aria-label":"Filter by "+g.name});
      label.textContent = short[i] || g.name;
      label.onclick = () => chooseGroup(i);
      label.onkeydown = event => {
        if (event.key === "Enter" || event.key === " ") {
          event.preventDefault();
          chooseGroup(i, true);
        }
      };
      placed.push({label, x, y});
    });

    function position() {
      if (!svg.contains(placed[0]?.label || null)) return;
      const boxes = [];
      for (const {label, x, y} of placed) {
        label.setAttribute("x", x);
        label.setAttribute("y", y);
        const r = label.getBBox();
        let best = Infinity, dx = 0, dy = 0;
        for (let v=-120; v<=120; v+=4) for (let u=-100; u<=100; u+=4) {
          const score = v*v + 1.4*u*u;
          if (score >= best) continue;
          const left = r.x+u, top = r.y+v, right = left+r.width, bottom = top+r.height;
          if (left<5 || right>width-5 || top<4 || bottom>height-4) continue;
          if (nodes.some(p => p.x>left-15 && p.x<right+15 && p.y>top-15 && p.y<bottom+15)) continue;
          if (boxes.some(b => left<b.x+b.width+6 && right>b.x-6 && top<b.y+b.height+5 && bottom>b.y-5)) continue;
          best = score;
          dx = u;
          dy = v;
        }
        label.setAttribute("x", x+dx);
        label.setAttribute("y", y+dy);
        boxes.push(label.getBBox());
      }
    }
    position();
    if (document.fonts.status === "loading") document.fonts.ready.then(position);
  }

  let selected = null, theme = null, lines;
  let tabStop = nodes[0];

  function moveFocus(p, event) {
    const directions = { ArrowLeft:[-1,0], ArrowRight:[1,0], ArrowUp:[0,-1], ArrowDown:[0,1] };
    const direction = directions[event.key];
    if (!direction) return;
    event.preventDefault();
    const [dx, dy] = direction;
    let nearest, best = Infinity;
    for (const q of nodes) {
      const x = q.x-p.x, y = q.y-p.y;
      const forward = x*dx + y*dy;
      const score = forward + 2*Math.abs(x*dy - y*dx);
      if (forward > 1 && score < best) {
        nearest = q;
        best = score;
      }
    }
    nearest?.dot.focus();
  }
  function highlight(paper) {
    lines.replaceChildren();
    const filtered = theme !== null || slider.value !== slider.max;
    svg.classList.toggle("rm-active", !!paper || filtered);
    const matches = paper?.related.filter(([q]) => q.year <= +slider.value) || [];
    for (const p of nodes) {
      const rank = matches.findIndex(([q]) => q === p);
      const active = p.year <= +slider.value && (theme === null || p.theme === theme);
      p.dot.classList.toggle("rm-lit", paper ? p === paper || rank >= 0 : active);
      p.dot.classList.toggle("rm-selected", p === paper);
      p.dot.setAttribute("aria-pressed", p === selected);
      p.mark.setAttribute("r", rank >= 0 ? 12 : p === paper ? 11 : 9);
      p.number.textContent = rank >= 0 ? rank + 1 : "";
      if (rank < 0) continue;
      const bend = (rank % 2 ? 1 : -1) * .14;
      const x = (paper.x+p.x)/2 + (p.y-paper.y)*bend;
      const y = (paper.y+p.y)/2 - (p.x-paper.x)*bend;
      draw("path", {d:"M"+paper.x+" "+paper.y+" Q"+x+" "+y+" "+p.x+" "+p.y,
        class:"rm-link rm-t"+paper.theme, "stroke-width":1.4+3.1*matches[rank][1]/matches[0][1]}, lines);
    }
    groups.forEach((g,i) => {
      if (!g.layer) return;
      const active = paper ? paper.theme : theme;
      g.label?.classList.toggle("rm-faint", active !== null && active !== i);
      g.label?.setAttribute("aria-pressed", theme === i);
      g.layer.style.display = contours.checked ? "" : "none";
      g.layer.classList.toggle("rm-faint", !!paper || (theme !== null && theme !== i) || slider.value !== slider.max);
    });
  }

  function preview(p) {
    if (p.year > +slider.value || selected) return;
    highlight(p);
    const label = document.createElement("strong");
    label.className = "rm-t" + p.theme;
    label.textContent = themes[p.theme];
    tip.replaceChildren(label, p.year + " · " + p.title);
    tip.hidden = false;
    const box = plot.getBoundingClientRect(), dot = p.dot.getBoundingClientRect();
    const left = dot.left + dot.width/2 - box.left - tip.offsetWidth/2;
    tip.style.left = Math.max(0, Math.min(left, box.width - tip.offsetWidth)) + "px";
    const top = dot.top - box.top - tip.offsetHeight - 5;
    tip.style.top = (top < 0 ? dot.bottom - box.top + 5 : top) + "px";
  }

  function button(text, action) {
    const el = document.createElement("button");
    el.type = "button";
    el.textContent = text;
    el.onclick = action;
    return el;
  }

  function showDetails(focus = false, reveal = true) {
    tip.hidden = true;
    highlight(selected);
    filterList();
    caption.replaceChildren();
    if (!selected && theme === null) {
      caption.textContent = "Select a theme to filter the list, or a dot to explore related papers.";
      return;
    }
    const p = selected;
    const i = p ? p.theme : theme;
    const header = document.createElement("div");
    header.className = "rm-heading rm-t" + i;
    const title = p ? button(themes[i], () => chooseGroup(i, true)) : document.createElement("strong");
    if (p) title.append(" · " + p.year + (!p.xy ? " · Estimated position" : ""));
    else title.textContent = themes[i] + " · " + groups[i].papers.filter(q => q.year <= +slider.value).length + " papers";
    header.append(title, button("Clear", () => reset(true)));
    caption.append(header);
    if (!p) {
      const jump = document.createElement("a");
      jump.href = "#publication-list";
      jump.textContent = "View filtered publications ↓";
      caption.append(jump);
      if (focus) jump.focus();
      return;
    }
    const link = document.createElement("a");
    link.href = "#" + encodeURIComponent(p.key);
    link.textContent = p.title + " ↘";
    caption.append(link);
    const note = document.createElement("p");
    const matches = p.related.filter(([q]) => q.year <= +slider.value);
    note.textContent = matches.length ? "Connected papers" : "No connections in this period.";
    caption.append(note);
    const list = document.createElement("ul");
    for (const [rank, [other, , shared, cited]] of matches.entries()) {
      const li = document.createElement("li");
      const b = button("", () => choosePaper(other, true));
      const meta = document.createElement("span");
      meta.className = "rm-t" + other.theme;
      meta.textContent = (rank + 1) + " · " + other.year;
      const detail = document.createElement("small");
      detail.textContent = shared + " shared reference" + (shared === 1 ? "" : "s") +
        (cited == null ? "" : " · " + cited + " co-citation" + (cited === 1 ? "" : "s"));
      const text = document.createElement("div");
      text.append(other.title, detail);
      b.append(meta, text);
      li.append(b);
      list.append(li);
    }
    caption.append(list);
    if (focus) link.focus();
    else if (reveal && narrow && header.getBoundingClientRect().top > window.innerHeight - 135) {
      // Reveal the title while keeping as much of the map in view as possible.
      window.scrollBy(0, header.getBoundingClientRect().top - window.innerHeight + 155);
    }
  }

  function chooseGroup(i, focus = false) {
    theme = theme === i ? null : i;
    selected = null;
    showDetails(focus);
  }
  function choosePaper(p, focus = false) {
    if (p.year > +slider.value) return;
    selected = selected === p ? null : p;
    theme = null;
    showDetails(focus);
  }
  function reset(restore) {
    const target = selected?.dot || tabStop.dot;
    selected = theme = null;
    if (restore) target.focus({preventScroll:true});
    showDetails();
  }

  function render() {
    svg.replaceChildren();
    landscape(narrow);
    labelThemes(narrow);
    lines = draw("g", { "pointer-events":"none" });
    for (const p of nodes) {
      const dot = p.dot = draw("g", { transform:"translate("+p.x+","+p.y+")",
        class:"rm-dot rm-t"+p.theme, role:"button", tabindex:p === tabStop ? 0 : -1,
        "aria-label":p.year+" · "+themes[p.theme]+" · "+p.title });
      draw("circle", { r:13, fill:"transparent" }, dot);
      p.mark = draw("circle", { class:"rm-mark", r:9, fill:"currentColor" }, dot);
      p.number = draw("text", { "text-anchor":"middle", y:4.5 }, dot);
      dot.onpointerenter = e => { if (e.pointerType !== "touch") preview(p); };
      dot.onfocus = () => {
        tabStop.dot.setAttribute("tabindex", -1);
        tabStop = p;
        dot.setAttribute("tabindex", 0);
        preview(p);
      };
      dot.onblur = dot.onpointerleave = () => { tip.hidden = true; highlight(selected); };
      dot.onclick = () => choosePaper(p);
      dot.onkeydown = e => {
        moveFocus(p, e);
        if (e.key === "Enter" || e.key === " ") {
          e.preventDefault();
          choosePaper(p, true);
        }
      };
    }
    showDetails(false, false);
  }
  slider.oninput = () => {
    selected = null;
    showDetails();
  };
  contours.onchange = () => highlight(selected);
  root.addEventListener("keydown", e => {
    if (e.key === "Escape") reset(true);
  });
  root.hidden = false;
  let narrow = plot.clientWidth < 610;
  render();
  new ResizeObserver(() => {
    if (narrow !== (plot.clientWidth < 610)) { narrow = !narrow; render(); }
  }).observe(plot);
})();
