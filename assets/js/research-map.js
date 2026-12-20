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

  // Rank neighbours once. The full network still determines the theme bands.
  for (const p of nodes) {
    p.related = [...p.neighbours].sort(([a, n], [b, m]) =>
      m - n || b.year - a.year || a.title.localeCompare(b.title)).slice(0, 3);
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
  function label(x, y, text, theme, align = "middle") {
    const el = draw("text", { x, y, "text-anchor": align, class: "rm-t" + theme });
    el.textContent = text;
    return el;
  }

  function themeLabel(i, x, y, align = "middle") {
    const group = groups[i];
    const el = label(x, y, group.name + " · " + group.papers.length, i, align);
    el.classList.add("rm-theme");
    el.setAttribute("role", "button");
    el.setAttribute("tabindex", 0);
    el.setAttribute("aria-label", group.name + ", " + group.papers.length + " papers");
    el.onclick = () => chooseGroup(i);
    el.onkeydown = e => {
      if (e.key === "Enter" || e.key === " ") {
        e.preventDefault();
        chooseGroup(i, true);
      }
    };
    group.label = el;
  }

  // A sunflower spiral spreads papers evenly as the bibliography grows.
  function map(narrow) {
    const centres = narrow
      ? [[100,112],[300,112],[300,321],[300,530],[100,530],[100,321]]
      : [[278,121],[522,121],[676,240],[522,359],[278,359],[124,240]];
    svg.setAttribute("viewBox", narrow ? "0 0 400 646" : "0 0 800 480");
    const radii = groups.map(g => Math.min(82, 30 + Math.sqrt(g.papers.length) * 13));
    for (const [pair, count] of bands) {
      const [a,b] = pair.split(",");
      const [[x,y],[u,v]] = [centres[a], centres[b]];
      const length = Math.hypot(u-x, v-y);
      const dx = (u-x)/length, dy = (v-y)/length;
      draw("line", { x1:x+dx*radii[a], y1:y+dy*radii[a],
        x2:u-dx*radii[b], y2:v-dy*radii[b],
        class: "rm-band", "stroke-width": 1 + Math.sqrt(count) * .8 });
    }
    groups.forEach(({papers}, i) => {
      const [x,y] = centres[i];
      const r = radii[i];
      const cloud = draw("circle", { cx:x, cy:y, r, class:"rm-cloud rm-t"+i });
      cloud.onclick = () => chooseGroup(i);
      themeLabel(i, x, y + (i < 2 ? -r-13 : r+21));
      papers.forEach((p, j) => {
        const angle = j * Math.PI * (3 - Math.sqrt(5)) + i;
        const radius = (r - 16) * Math.sqrt((j + .5) / papers.length);
        p.x = x + radius * Math.cos(angle);
        p.y = y + radius * Math.sin(angle);
      });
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
      const mid = top + height / 2;
      draw("line", { x1:narrow ? 56 : 214, x2:narrow ? 332 : 236+years.length*54,
        y1:mid, y2:mid, class:"rm-guide" });
      if (narrow) label(46, mid + 5, row, "", "end");
      else themeLabel(groups.indexOf(row), 198, mid + 5, "end");
      cells.forEach((cell, i) => cell.forEach((paper, j) => {
        paper.x = narrow ? 75 + step * (j % cols) : 238 + i * 54 + (cell.length > 1 ? j % 2 * step - 13 : 0);
        paper.y = top + height / 2 + (Math.floor(j / cols) - (Math.ceil(cell.length / cols)-1)/2) * step;
      }));
      top += height;
    });
    if (!narrow) years.forEach((year,i) => label(238 + i * 54, top + 18, year, ""));
    svg.setAttribute("viewBox", "0 0 " + (narrow ? 340 : 230 + years.length * 54) + " " + (top + 30));
  }

  let selected = null, theme = null, lines, time = false;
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
    svg.classList.toggle("rm-active", !!paper || theme !== null);
    const matches = new Map(paper?.related);
    for (const p of nodes) {
      const count = matches.get(p);
      p.dot.classList.toggle("rm-lit", paper ? p === paper || !!count : p.theme === theme);
      p.dot.classList.toggle("rm-selected", p === paper);
      p.dot.setAttribute("aria-pressed", p === selected);
      if (count) draw("line", { x1:paper.x, y1:paper.y, x2:p.x, y2:p.y,
        class:"rm-link rm-t"+paper.theme, "stroke-width":Math.min(4, 1 + Math.sqrt(count)/2) }, lines);
    }
    groups.forEach((g,i) => g.label?.setAttribute("aria-pressed", i === theme));
  }

  function preview(p) {
    highlight(p);
    tip.textContent = p.year + " · " + p.title;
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
    caption.replaceChildren();
    if (!selected && theme === null) {
      caption.textContent = "Choose a theme to browse its papers or a dot to see related work.";
      return;
    }
    const p = selected;
    const i = p ? p.theme : theme;
    const header = document.createElement("div");
    header.className = "rm-heading rm-t" + i;
    const title = p ? button(themes[i], () => chooseGroup(i, true)) : document.createElement("strong");
    if (p) title.append(" · " + p.year + (p.inferred ? " · Matched by text" : ""));
    else title.textContent = themes[i] + " · " + groups[i].papers.length + " papers";
    header.append(title, button("Clear", () => reset(true)));
    caption.append(header);
    if (p) {
      const link = document.createElement("a");
      link.href = "#" + encodeURIComponent(p.key);
      link.textContent = p.title + " ↘";
      caption.append(link);
      const note = document.createElement("p");
      note.textContent = p.related.length ? "Related papers by shared references" : "No shared references indexed yet.";
      caption.append(note);
    }
    const list = document.createElement("ul");
    const items = p ? p.related : groups[i].papers.map(q => [q, 0]);
    for (const [other, count] of items) {
      const li = document.createElement("li");
      const b = button(other.title, () => choosePaper(other, true));
      const meta = document.createElement("span");
      meta.className = "rm-t" + other.theme;
      meta.textContent = count ? count + (count === 1 ? " source" : " sources") : other.year;
      b.prepend(meta);
      li.append(b);
      list.append(li);
    }
    caption.append(list);
    if (focus) caption.querySelector("a, li button")?.focus();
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
    selected = selected === p ? null : p;
    theme = null;
    showDetails(focus);
  }
  function reset(restore) {
    const target = selected?.dot || groups[theme]?.label;
    selected = theme = null;
    if (restore) (target || views[Number(time)]).focus({preventScroll:true});
    showDetails();
  }

  function render() {
    svg.replaceChildren();
    groups.forEach(g => g.label = null);
    if (time) timeline(narrow); else map(narrow);
    lines = draw("g", { "pointer-events":"none" });
    for (const p of nodes) {
      const dot = p.dot = draw("g", { transform:"translate("+p.x+","+p.y+")",
        class:"rm-dot rm-t"+p.theme, role:"button", tabindex:p === tabStop ? 0 : -1,
        "aria-label":p.year+" · "+themes[p.theme]+" · "+p.title });
      draw("circle", { r:13, fill:"transparent" }, dot);
      draw("circle", { r:8, fill:"currentColor" }, dot);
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
  views.forEach((button,i) => button.onclick = () => {
    time = i === 1;
    views.forEach(b => b.setAttribute("aria-pressed", b === button));
    render();
  });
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
