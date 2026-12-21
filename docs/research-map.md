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

### Adding works without moving existing dots

The trial used five nearest published SPECTER2 neighbours to suggest a theme. It reproduced 53 of 65 assignments in leave-one-out checks and four of seven earlier editorial assignments for held-out preprints. Two papers about sex differences moved from causal inference to genetics. The epigenetic-clock paper had five different votes. These small comparisons measure agreement with previous labels. They do not evaluate the simpler word-overlap rule used during a site build.

## What happens on a build

1. Jekyll Scholar renders dated entries from [papers.bib](../_bibliography/papers.bib). The [map plugin](../_plugins/research_map.rb) derives the year headings and matches records by normalized DOI. Keep preprints and duplicate versions out of this published-only file. There is no automatic preprint reconciliation.
2. The [refresh helper](../bin/research_map.rb) checks the bibliography and refresh scripts against a cache fingerprint. On a change it requests outgoing reference lists from OpenAlex. [R](../bin/research_map.R) counts shared references and runs weighted Leiden with cosine normalization, resolution 1.4 and 100 seeds. These reference communities are stored for diagnostics. They do not overwrite the nine displayed themes.
3. The [landscape snapshot](../_data/research_landscape.json) supplies the curated theme, positions and ranked connections for each known DOI. Removing a bibliography record removes its dot and links to it on the next build. Changing the DOI makes it a new record until the snapshot is updated.
4. A new record can receive a provisional theme from title and abstract word overlap. Each candidate needs at least four shared terms. The score is the sum of the three best cosine similarities divided by three. The winning theme needs a score of at least 0.12 and a margin of 0.02. Grey papers do not vote. The browser places a match near linked papers or its theme. Its connections use shared references only. An uncertain match remains in the list. Look for **Research map** warnings identifying both cases.
5. A cache hit reuses the graph. When refresh fails, the last good graph is used if available. Curated data and the bibliography still work without a cache. There is no scheduled refresh or automated commit.

### Maintaining the snapshot

Each DOI has a zero-based theme index, desktop and mobile coordinates and up to five related papers. The final category is grey. Link tuples hold target DOI, score, shared reference count and co-citation count. The two cosine similarities are each scaled by their positive 95th percentile. Co-citation receives a weight of 0.4 multiplied by the smaller citation count divided by ten, capped at 0.4. Shared references receive the remainder. Only co-citation is used when a reference list is absent.

The automated build does not retrieve incoming citations, run SPECTER2 or BERTopic, or rewrite this snapshot. To promote a provisional paper, review the assignment, add its DOI record and update relevant neighbours. Recompute the projection and rankings separately if the collection changes substantially. The exploratory scripts, comparison pages and model files are outside this site repository. A full regeneration pipeline is not bundled here.

### Checks and recovery

- Run `bundle exec ruby bin/test_research_map.rb` for offline checks with temporary records, a real R clustering run and simulated API failures.
- Run `bundle exec jekyll build` and inspect the map warnings, year headings, filter counts and citation links. Check both desktop and mobile if changing positions or labels.
- Force a local OpenAlex refresh without removing your regular cache using `RESEARCH_MAP_CACHE="$(mktemp -d)" bundle exec jekyll build`. This populates a temporary cache only.
- The [GitHub action](../.github/actions/research-map/action.yml) restores the graph and installs R dependencies on a cache miss. Pull requests build a preview. Pushes to the configured deployment branches build and deploy. The optional OpenAlex key is passed only to the deployment step.
