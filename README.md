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

Add published records to `_bibliography/papers.bib` and build normally. The publications page derives its year headings from the bibliography. The map uses the seven reviewed themes in `_data/research_landscape.json`. For a new DOI, SPECTER3-Large compares the title and available abstract with curated papers and estimates a theme. The map recomputes all positions together with t-SNE when papers, text or themes change. Check the build log for papers marked as estimated or list only.

GitHub Actions sets up `uv` automatically. For a local rebuild, put `uv` on your PATH. The reviewed map builds without downloading a model. After a change to the publication texts or DOI set, uncached inference downloads Python 3.11 if needed, the dependencies and about 8 GB of model weights. The build caches vectors and the projection. If the projection fails, the site falls back to the saved positions.

When the bibliography changes, Jekyll refreshes OpenAlex references. Ruby counts shared references for papers without a reviewed ranking. The seven themes and existing hybrid citation rankings stay fixed. GitHub Actions caches successful refreshes. Run `bundle exec ruby bin/test_research_map.rb` for offline checks.

See the [research map decision log](docs/research-map.md) for the experiments, update process and snapshot maintenance.

## Deployment

Pull requests build with read-only permissions and publish a review artifact. A push to `master` runs `bin/deploy`, rebuilds the site, and publishes the generated output to `gh-pages` for the `sjfandrews.com` custom domain.
