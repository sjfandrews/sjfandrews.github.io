# Research landscape decision log

This is a development record for the [publications page](../_pages/publications.md). Jekyll excludes this directory from the deployed site. The counts below describe the December 2026 experiments.

## Current map and maintenance history

**28 December 2026** · The [seven-theme snapshot](../_data/research_landscape.json) covers all 68 publications. The [build process](#what-happens-on-a-build) keeps the reviewed groups stable and estimates a theme for each new paper. [Snapshot maintenance](#maintaining-the-snapshot) explains how to review and save changes.

| Milestone | Record |
| --- | --- |
| OpenAlex prototype | Commit `43ba50f` added bibliographic coupling and diagnostic Leiden communities. |
| Nine-theme landscape | Commit `5e1e088` introduced the curated topographic map with hybrid citation links. |
| Automatic placement | Commit `8899cfb` added Caballero et al., expanded abstract coverage and used SPECTER2 for new papers. |
| Seven-theme landscape | Branch `codex/seven-research-themes` adopted the balanced SPECTER3-Large result. See [model comparisons](#seven-themes-from-specter3-large) and [cleanup and verification](#cleanup-and-verification). |

## What we tried

| Question | Trials | Decision |
| --- | --- | --- |
| What counts as a paper? | The combined bibliography held 75 unique works after replacing two preprints with their published versions. Seven were preprints and one published essay was absent from the website. | Use the website bibliography. The first public-page snapshot contains 67 works, including 65 assigned to themes and two grey points. |
| Which papers belong together? | Compared six methods on the same 75 works. The table below gives their default results. | Use fine BERTopic and semantic neighbours as starting points for editorial review. Shared references sometimes grouped distinct subjects such as COVID-19 and causal inference. Co-citation alone missed newer work. |
| Where should dots go? | Compared PCA, UMAP and t-SNE projections of normalized SPECTER2 embeddings. Also compared force-directed networks with landscapes. | Project titles and available abstracts with t-SNE at perplexity 15. Keep the landscape fixed while exploring links. Two COVID updates used titles alone. |
| How many themes? | Compared eight, nine and ten themes at the same coordinates. | Merge the five prediction and three precision prevention papers into **Dementia risk & prevention**. Keep the four ancestry papers separate. |
| Which visual style? | Compared points alone, topographic lines and shaded islands. Also tried a timeline, a separate legend and labels shown only on hover. | Use topographic lines, direct clickable labels, a year slider and numbered connections on hover or selection. Keep the full chronological list below. |

In the first version, the short open reading frame review sat with multi-omics. The conference commentary and GWAS file-format paper were grey, with no contours. The reading essay was left out because it was absent from the site bibliography.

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

The 68-paper bibliography had 30 records without abstracts. A DOI and title check supplied 24 abstracts from PubMed and five from OpenAlex. The online conference commentary, then shown in grey, has no abstract in either source. The site uses its title alone.

We compared the original layout with two fresh projections of all 68 papers. A coloured paper was flagged when at most one of its five closest coloured dots had the same label. On desktop the original map flagged six papers, the text-only rebuild flagged five and the theme-guided map flagged none. The last count measures display coherence. It cannot validate the labels because they influence placement. Inspect the nearest neighbours in the original SPECTER2 vectors separately when reviewing themes.

The three most isolated papers in the original layout concerned mild behavioural impairment, DNA repair and cardiometabolic risk, and postinfection proteomics. The other three were the UDS measurement study and two causal inference studies on modifiable risk factors and education. We retained the curated labels for that comparison.

### Reviewing risk and prevention

We moved three papers from Cognitive aging to Dementia risk & prevention after reviewing their focus on modifiable exposures, genetic interactions and treatment choice. They cover DNA repair and cardiometabolic risk, alcohol use and APOE ε4, and antihypertensive drug class. The revised themes contain eight and twelve papers respectively. Reprojecting all 68 papers with the same settings placed each moved paper near at least three others in its new theme among its five nearest coloured dots. The short open reading frames review was isolated on both layouts and the UDS measurement study was flagged on desktop. We retained their original themes.

### Adjusting the theme weight

After the three reassignments, we compared scales from 0.120 to 0.160 in steps of 0.001. At 0.158 the short open reading frames review has four Multi-omics neighbours among its five closest coloured dots. The UDS measurement paper has three Cognitive aging neighbours. The results hold on both desktop and mobile. No paper meets the isolation criterion in this version. These counts depend on the current collection and may change with the next rebuild. The scale affects the projection only.

### Seven themes from SPECTER3-Large

We compared SPECTER3-Large with the existing nine labels, a weighted blend of SPECTER2 and SPECTER3-Large, and independent community detection on SPECTER3-Large vectors. The selected map is the seven-group result from the third approach. Caballero joins Cognitive aging & resilience. The VCF methods paper joins COVID-19 genetics & GWAS methods. The conference commentary joins Dementia risk assessment & communication.

#### Model comparisons

The first two approaches tested agreement with the nine earlier themes. Each themed paper took a turn as the held-out paper and its five closest other themed neighbours voted. The two grey contributions sat out both tests. For the separate 2026 test, only earlier publications voted.

| Model | Held-out matches out of 66 | 2026 matches out of 11 | Same-theme neighbours out of 330 |
| --- | ---: | ---: | ---: |
| SPECTER2 | 57 | 9 | 207 |
| SPECTER3-Base, preliminary trial | 52 | 8 | 208 |
| SPECTER3-Large | 52 | 8 | 214 |
| Equal SPECTER2 and SPECTER3-Large blend | 53 | 8 | 215 |

The explorer varied the Large share of cosine similarity from 0% to 100% in 10-point steps. The previous labels had already been informed by SPECTER2. The independent discovery experiment used all 68 texts without their existing labels.

#### Independent discovery

We followed the [SciSciNet-v2 SPECTER3 workflow](https://github.com/resci-org/sciscinet_v2_specter3) for title and abstract formatting. The inputs came from the site bibliography. We encoded 68 titles and 67 abstracts with [SPECTER3-Large](https://huggingface.co/allenai/specter3-large), revision `e148273569bf2a7ef471c5d2281985b51a19ac56`. Each text produced a normalized 2,560-dimensional vector from its last real token. The longest text used 1,060 of the 4,096 available tokens.

For each paper we kept its four to eight nearest neighbours by cosine similarity, averaged the two directed edge weights with missing edges counted as zero, and ran Leiden modularity with 20 seeds for each neighbourhood size. We scanned resolutions 0.4 through 2.5 in steps of 0.1. At each resolution, we used average linkage on one minus the fraction of runs in which each pair clustered together, cut at 0.5. Groups smaller than three were left unassigned.

| Explorer setting | Resolution | Groups | Unassigned | Borderline | Mean agreement |
| --- | ---: | ---: | ---: | ---: | ---: |
| Broad | 0.5 | 5 | 0 | 1 | 88.7% |
| **Balanced, selected** | **0.8** | **7** | **0** | **1** | **93.9%** |
| Fine | 2.2 | 9 | 2 | 4 | 90.5% |
| Finest | 2.5 | 10 | 2 | 7 | 90.5% |

A grouped paper was marked borderline if its mean agreement with fellow members was below 60% or at most one of its five nearest texts shared its group. At the selected resolution this flagged the paper on APOE and incident depression. The finer settings separated cognitive resilience from cognitive decline. At the finest setting, multi-omics separated from AD genetics and included the short open reading frame review.

At resolution 0.8, mean agreement between a paper and the other members of its group was 93.9% over 100 runs, the highest of the 22 settings. This measures repeatability. The theme names reflect a subsequent reading of the papers. We kept the original group membership, including the two previously grey papers. The prior hybrid citation links are unchanged.

| Theme in the snapshot | Papers |
| --- | ---: |
| Cognitive aging & resilience | 14 |
| AD genetics & molecular mechanisms | 14 |
| Mitochondrial genetics & aging | 11 |
| Causal inference & modifiable risks | 8 |
| Ancestry, APOE & risk prediction | 8 |
| Dementia risk assessment & communication | 7 |
| COVID-19 genetics & GWAS methods | 6 |

The standalone comparison and its reproducibility archive are kept outside the website in the local `research-map-explorer` folder. Open `specter3-large/index.html` to compare the maps. The file `specter3-large-analysis.zip` contains vectors, group assignments, analysis scripts, run results and rebuild instructions. It omits the model weights. To revisit the number of themes, use that archive and review names against the new memberships before updating the website.

### Cleanup and verification

**28 December 2026** · The publications page now credits the SciSciNet-v2 workflow under “How the map works”. The design credits and citation ranking remain in place.

- Retired the SPECTER2 encoder and its build configuration. The SPECTER3-Large encoder, caches and reviewed snapshot now handle automatic placement. The snapshot key lets unchanged builds skip model downloads.
- Removed `bin/research_map.R` and the R dependency installation in GitHub Actions. The script previously ran 100 seeds of Leiden at resolution 1.4 on a cosine-normalized shared-reference graph. Only its overlap counts reached the page. The semantic Leiden experiment above remains the basis of the seven themes.
- Kept the OpenAlex reference lists and replaced the intermediate graph with direct counts for papers that need fallback links. Consolidated cache writes, removed an unused sort and simplified the map styles. The reference cache shrank from 113,464 to 59,649 bytes with the same 68 reference lists.
- Compared the new counts with the previous graph. All 872 pairs with shared references matched. The full rendered map data matched before and after cleanup, including all 68 papers, both sets of coordinates and 328 directed links. A separate comparison matched all 68 theme assignments and all desktop coordinates to the selected standalone result.
- Verified the encoder on a title alone and a title with an abstract. When held out, Caballero returned to Cognitive aging & resilience. Offline tests cover cache reuse, duplicate references, ties, missing papers, service failures and fallback to the old cache format.
- Built the production site with Ruby 3.3.5 and Bundler 4.0.6. At 320, 390, 720 and 1,350 pixels, checked all seven filters, closed contours, label spacing, the year slider, related papers and the SciSciNet link. The upgrade audit had no blocking findings. Its existing acknowledgement warning concerns the unrelated `_layouts/about.liquid` override.

## What happens on a build

1. Jekyll Scholar renders dated entries from [papers.bib](../_bibliography/papers.bib). The [map plugin](../_plugins/research_map.rb) derives the year headings and matches records by normalized DOI. Keep preprints and duplicate versions out of this published-only file. There is no automatic preprint reconciliation.
2. The [refresh helper](../bin/research_map.rb) fingerprints the bibliography and its own source. On a change it requests outgoing reference lists from OpenAlex and caches them in `snapshot.json`. For papers without a saved ranking, the map plugin counts distinct references shared with each other mapped paper. It keeps up to five positive overlaps, ranked by count and then DOI. Older caches can still supply reference lists if OpenAlex is unavailable.
3. The [landscape snapshot](../_data/research_landscape.json) supplies the curated theme, fallback positions and ranked connections for each known DOI. Removing a bibliography record removes its dot and links to it on the next build. Changing the DOI makes it a new record until the snapshot is updated.
4. For new DOIs, [the theme helper](../bin/research_themes.rb) compares title and available abstract using [SPECTER3-Large](../bin/specter3.py) with the normalized final token of each text. The five closest curated papers by cosine similarity vote. Grey papers and provisional assignments never vote. A theme needs at least two votes. The closest neighbour among tied themes breaks a tie.
5. [The layout script](../bin/research_layout.py) appends a one-hot theme vector scaled by about 0.383 to each unit SPECTER3-Large vector. This rescales the earlier 0.158 by the ratio of median fifth-neighbour distances in the two models. Grey contributions get zeros. This is a display choice. SPECTER3-Large voting is independent of the added coordinates. The script runs t-SNE over all mapped papers with perplexity 15 and seed 21, aligns the orientation to the snapshot by rotation or reflection, and separates overlapping dots on each screen size. Labels follow the dense core of each theme. The year slider leaves the projection unchanged.
6. When DOI, title, abstract and theme inputs match the saved `snapshot_key`, Jekyll uses the reviewed positions directly. Otherwise the first uncached inference uses `uv run` with the Python version and packages specified in the script. Inference runs on the build machine. Only model files and dependencies need downloading. Model weights (about 8 GB) live in `.bundle/specter3` or `HF_HUB_CACHE`. The embedding cache (`.research-map-cache/specter3.json` or `RESEARCH_MAP_VECTORS`) is keyed by text and encoder version. The layout cache (`layout.json` or `RESEARCH_MAP_LAYOUT`) tracks the DOI set, titles, abstracts, themes, reference orientation and scripts. GitHub Actions caches vectors and layouts separately from OpenAlex. Local builds need `uv` on PATH for uncached inference.
7. If the OpenAlex refresh fails, the build reuses the last available reference lists. If the semantic rebuild fails, saved positions remain available. Unmatched entries stay in the publication list. Embeddings and placement use the bibliography independently of OpenAlex. There is no scheduled refresh or automated commit.

### Maintaining the snapshot

Each DOI has a zero-based theme index, desktop and mobile coordinates and up to five related papers. The final category is reserved for grey dots and is currently empty. Link tuples hold target DOI, score, shared reference count and co-citation count. The two cosine similarities are each scaled by their positive 95th percentile. Co-citation receives a weight of 0.4 multiplied by the smaller citation count divided by ten, capped at 0.4. Shared references receive the remainder. Only co-citation is used when a reference list is absent.

The automated build leaves incoming citation analysis, semantic theme discovery and snapshot changes to editorial review.

1. Review the provisional theme and the new positions. Match the generated graph’s BibTeX keys to normalized DOIs in the bibliography.
2. Save the reviewed theme and both `xy` and `mobile` for every mapped DOI. A new paper can move the other dots.
3. Omit `related` to use shared references. Add curated hybrid rankings when available and review relevant neighbours.
4. Regenerate `snapshot_key` with `ResearchThemes.snapshot_key(texts, papers, grey)` using the normalized DOI-to-text pairs in `layout`, the reviewed papers and the index of the grey category. A stale or missing key triggers the usual layout cache and refresh process.

### Checks and recovery

- Run `bundle exec ruby bin/test_research_map.rb` for offline checks with temporary records, shared-reference counts and simulated API failures.
- Run `bundle exec jekyll build` and inspect the map warnings, year headings, filter counts and citation links. Check both desktop and mobile if changing positions or labels.
- Force a local OpenAlex refresh without removing your regular cache using `RESEARCH_MAP_CACHE="$(mktemp -d)" bundle exec jekyll build`. This populates a temporary cache only.
- The [GitHub action](../.github/actions/research-map/action.yml) keeps previous reference lists available while a refresh runs. Pull requests build a preview. Pushes to the configured deployment branches build and deploy. The optional OpenAlex key is passed only to the deployment step.
