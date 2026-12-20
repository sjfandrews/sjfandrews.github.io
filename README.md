# sjfandrews.com

Source for Shea J. Andrews's academic website at [sjfandrews.com](https://sjfandrews.com). The site is built with Jekyll and the pinned al-folio v1.2 plugin runtime.

## Local development

Use Ruby 3.3.5 and Bundler 4.0.6:

```sh
bundle install
bundle exec jekyll serve
```

The local site is available at `http://127.0.0.1:4000/` by default.

## Content

- `_pages/` contains the main pages and navigation front matter.
- `_projects/` and `_news/` contain research projects and announcements.
- `_bibliography/papers.bib` contains publication metadata.
- `_data/cv.yml` contains the RenderCV-formatted web CV.
- `_data/socials.yml` contains public social links.
- `assets/img/publication_preview/` and `assets/pdf/` contain publication images and downloads.

Theme runtime files are supplied by the pinned `al_folio_core` and related `al_*` gems. Intentional local overrides are recorded in `.al-folio-overrides.yml` so dependency updates can flag upstream drift.

## Research map

Edit `_bibliography/papers.bib` and build as usual. On a changed bibliography, Jekyll requests public DOI and reference data from OpenAlex. It runs weighted Leiden clustering in R at resolution 1.4 with 100 starts. Reference overlap is normalized by the geometric mean of reference counts. The build log reports theme changes.

The published labels and fallback graph live in `_data/research_map.json`. Each paper row holds a DOI and a zero-based theme index. A null theme keeps the item in the publication list only. Link endpoints are row indices, so preserve row order. Clusters inherit the most common established label among their members. Unmatched papers can appear by text similarity without creating artificial citation links.

GitHub Actions prepares R and caches the last successful graph. An optional `OPENALEX_API_KEY` repository secret is used only on deployment. Local refreshes need R with `igraph`, `Matrix` and `jsonlite`. If the API or R is unavailable, the site uses its last good snapshot or the checked-in graph. A newly published paper missing from OpenAlex is checked again on the next bibliography change. To refresh sooner locally, use a fresh `RESEARCH_MAP_CACHE` directory. Run `bundle exec ruby bin/test_research_map.rb` for offline checks.

## Deployment

Pull requests build with read-only permissions and publish a review artifact. A push to `master` runs `bin/deploy`, rebuilds the site, and publishes the generated output to `gh-pages` for the `sjfandrews.com` custom domain.
