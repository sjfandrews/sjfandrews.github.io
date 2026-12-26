# Research landscape decision log

This is a development record for the [publications page](../_pages/publications.md). Jekyll excludes this directory from the deployed site. The counts below describe the December 2026 experiments.

## What we tried

| Question | Trials | Decision |
| --- | --- | --- |
| What counts as a paper? | The combined bibliography held 75 unique works after replacing two preprints with their published versions. Seven were preprints and one published essay was absent from the website. | Use the website bibliography. The first public-page snapshot contains 67 works, including 65 assigned to themes and two grey points. |
| Which papers belong together? | Compared six methods on the same 75 works. The table below gives their default results. | Use fine BERTopic and semantic neighbours as starting points for editorial review. Shared references sometimes grouped distinct subjects such as COVID-19 and causal inference. Co-citation alone missed newer work. |
| Where should dots go? | Compared PCA, UMAP and t-SNE projections of normalized SPECTER2 embeddings. Also compared force-directed networks with landscapes. | Project titles and available abstracts with t-SNE at perplexity 15. Keep the landscape fixed while exploring links. Two COVID updates used titles alone. |
| How many themes? | Compared eight, nine and ten themes at the same coordinates. | Merge the five prediction and three precision prevention papers into **Dementia risk & prevention**. Keep the four ancestry papers separate. |
| Which visual style? | Compared points alone, topographic lines and shaded islands. Also tried a timeline, a separate legend and labels shown only on hover. | Use topographic lines, direct clickable labels, a year slider and numbered connections on hover or selection. Keep the full chronological list below. |

The short open reading frame review sits with multi-omics. The conference commentary and GWAS file-format paper are grey, with no contours. The reading essay was left out because it was absent from the site bibliography.

### Exploratory comparison

| Method | Themes | Assigned out of 75 |
| --- | ---: | ---: |
| Bibliographic coupling | 6 | 72 |
| Co-citation | 8 | 54 |
| Equal-weight bibliometric hybrid | 5 | 74 |
| Semantic neighbours with Leiden | 7 | 75 |
| BERTopic, medium | 8 | 74 |
| Three-way hybrid, 40% coupling, 20% co-citation, 40% text | 7 | 75 |

Fine BERTopic used four UMAP neighbours, five dimensions and an HDBSCAN minimum cluster size of three. It yielded ten groups and two outliers. It separated resilience from cognitive decline, but mixed ancestry, age at onset and causal inference. The final names and assignments are editorial decisions. Coverage and clustering stability alone did not establish scientific coherence.

### Initial trial with fixed positions

The trial used five nearest published SPECTER2 neighbours to suggest a theme. It reproduced 53 of 65 assignments in leave-one-out checks and four of seven earlier editorial assignments for held-out preprints. Two papers about sex differences moved from causal inference to genetics. The epigenetic-clock paper had five different votes. These small comparisons measure agreement with previous labels. The trial preceded the merge into nine themes.

For Caballero et al. (2026), the original word-overlap rule suggested Cognitive aging. Averaging the coordinates of its five citation links put the dot among Ancestry papers. With Caballero held out, SPECTER2 placed it with its three closest neighbours in **Dementia risk & prevention**. We saved that assignment in both layouts. The paper keeps its five shared-reference links independently of placement.

### Rebuilding the whole landscape

The 68-paper bibliography had 30 records without abstracts. A DOI and title check supplied 24 abstracts from PubMed and five from OpenAlex. The grey online conference commentary has no abstract in either source. The site uses its title alone.

We compared the original layout with two fresh projections of all 68 papers. A coloured paper was flagged when at most one of its five closest coloured dots had the same label. On desktop the original map flagged six papers, the text-only rebuild flagged five and the theme-guided map flagged none. The last count measures display coherence. It cannot validate the labels because they influence placement. Inspect the nearest neighbours in the original SPECTER2 vectors separately when reviewing themes.

The three most isolated papers in the original layout concerned mild behavioural impairment, DNA repair and cardiometabolic risk, and postinfection proteomics. The other three were the UDS measurement study and two causal inference studies on modifiable risk factors and education. We retained the curated labels for that comparison.

### Reviewing risk and prevention

We moved three papers from Cognitive aging to Dementia risk & prevention after reviewing their focus on modifiable exposures, genetic interactions and treatment choice. They cover DNA repair and cardiometabolic risk, alcohol use and APOE ε4, and antihypertensive drug class. The revised themes contain eight and twelve papers respectively. Reprojecting all 68 papers with the same settings placed each moved paper near at least three others in its new theme among its five nearest coloured dots. The short open reading frames review was isolated on both layouts and the UDS measurement study was flagged on desktop. We retained their original themes.

### Adjusting the theme weight

After the three reassignments, we compared scales from 0.120 to 0.160 in steps of 0.001. At 0.158 the short open reading frames review has four Multi-omics neighbours among its five closest coloured dots. The UDS measurement paper has three Cognitive aging neighbours. The results hold on both desktop and mobile. No paper meets the isolation criterion in this version. These counts depend on the current collection and may change with the next rebuild. The scale affects the projection only.

## What happens on a build

1. Jekyll Scholar renders dated entries from [papers.bib](../_bibliography/papers.bib). The [map plugin](../_plugins/research_map.rb) derives the year headings and matches records by normalized DOI. Keep preprints and duplicate versions out of this published-only file. There is no automatic preprint reconciliation.
2. The [refresh helper](../bin/research_map.rb) checks the bibliography and refresh scripts against a cache fingerprint. On a change it requests outgoing reference lists from OpenAlex. [R](../bin/research_map.R) counts shared references and runs weighted Leiden with cosine normalization, resolution 1.4 and 100 seeds. These reference communities are stored for diagnostics. They do not overwrite the nine displayed themes.
3. The [landscape snapshot](../_data/research_landscape.json) supplies the curated theme, fallback positions and ranked connections for each known DOI. Removing a bibliography record removes its dot and links to it on the next build. Changing the DOI makes it a new record until the snapshot is updated.
4. For new DOIs, [the theme helper](../bin/research_themes.rb) compares title and available abstract using [SPECTER2](../bin/specter2.py) with the proximity adapter. The five closest curated papers by cosine similarity vote. Grey papers and provisional assignments never vote. A theme needs at least two votes. The closest neighbour among tied themes breaks a tie.
5. [The layout script](../bin/research_layout.py) appends a one-hot theme vector scaled by 0.158 to each unit SPECTER2 vector. Grey contributions get zeros. This is a display choice. SPECTER2 voting is independent of the added coordinates. The script runs t-SNE over all mapped papers with perplexity 15 and seed 21, aligns the orientation to the snapshot by rotation or reflection, and separates overlapping dots on each screen size. Labels follow the dense core of each theme. The year slider leaves the projection unchanged.
6. The first uncached inference uses `uv run` with the Python version and packages specified in the script. Inference runs on the build machine. Only model files and dependencies need downloading. Model weights live in `.bundle/specter2` or `HF_HUB_CACHE`. The embedding cache (`.research-map-cache/specter2.json` or `RESEARCH_MAP_VECTORS`) is keyed by text and encoder version. The layout cache (`layout.json` or `RESEARCH_MAP_LAYOUT`) tracks the DOI set, titles, abstracts, themes, reference orientation and scripts. GitHub Actions caches vectors and layouts separately from OpenAlex. Local builds need `uv` on PATH for uncached inference.
7. If the OpenAlex refresh fails, the last good graph is used when available. If the semantic rebuild fails, saved positions remain available. Unmatched entries stay in the publication list. Embeddings and placement use the bibliography independently of OpenAlex. There is no scheduled refresh or automated commit.

### Maintaining the snapshot

Each DOI has a zero-based theme index, desktop and mobile coordinates and up to five related papers. The final category is grey. Link tuples hold target DOI, score, shared reference count and co-citation count. The two cosine similarities are each scaled by their positive 95th percentile. Co-citation receives a weight of 0.4 multiplied by the smaller citation count divided by ten, capped at 0.4. Shared references receive the remainder. Only co-citation is used when a reference list is absent.

The automated build does not retrieve incoming citations, rerun BERTopic or rewrite this snapshot. To promote a provisional paper, review its assignment and save its DOI, theme, `xy` and `mobile` from the generated graph. Omit `related` to keep the five strongest shared-reference links from the OpenAlex graph. Add curated hybrid rankings when available and review relevant neighbours. The projection updates automatically. The exploratory comparisons, model weights and incoming citation analysis are outside this site repository.

### Checks and recovery

- Run `bundle exec ruby bin/test_research_map.rb` for offline checks with temporary records, a real R clustering run and simulated API failures.
- Run `bundle exec jekyll build` and inspect the map warnings, year headings, filter counts and citation links. Check both desktop and mobile if changing positions or labels.
- Force a local OpenAlex refresh without removing your regular cache using `RESEARCH_MAP_CACHE="$(mktemp -d)" bundle exec jekyll build`. This populates a temporary cache only.
- The [GitHub action](../.github/actions/research-map/action.yml) restores the graph and installs R dependencies on a cache miss. Pull requests build a preview. Pushes to the configured deployment branches build and deploy. The optional OpenAlex key is passed only to the deployment step.
