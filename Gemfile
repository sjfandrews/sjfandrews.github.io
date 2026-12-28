source 'https://rubygems.org'

ruby '3.3.5'

gem 'jekyll'

# Core plugins that directly affect site building
group :jekyll_plugins do
    # Temporary until upstream PR #2 ships with support for css_parser 3.
    gem 'jekyll-3rd-party-libraries', '= 0.0.2',
        git: 'https://github.com/george-gca/jekyll-3rd-party-libraries.git',
        ref: '489927d8bcf83b841d0f458f97bb403938511ff9'
    gem 'jekyll-archives-v2'
    gem 'jekyll-cache-bust'
    gem 'jekyll-email-protect'
    gem 'jekyll-feed'
    gem 'jekyll-get-json'
    gem 'jekyll-imagemagick'
    gem 'jekyll-jupyter-notebook'
    gem 'jekyll-link-attributes'
    gem 'jekyll-minifier'
    gem 'jekyll-paginate-v2'
    gem 'jekyll-regex-replace'
    gem 'jekyll-scholar'
    gem 'jekyll-sitemap'
    gem 'jekyll-socials'
    gem 'jekyll-tabs'
    gem 'jekyll-terser', :git => "https://github.com/RobertoJBeltran/jekyll-terser.git"
    gem 'jekyll-toc'
    gem 'jekyll-twitter-plugin'
    gem 'jemoji'

    gem 'classifier-reborn'  # used for content categorization during the build
end

# Gems for development or external data fetching (outside :jekyll_plugins)
group :other_plugins do
    gem 'css_parser', '~> 3.0'
    gem 'activesupport', '~> 8.1', '>= 8.1.4.1', require: false
    gem 'observer'       # used by jekyll-scholar
    gem 'ostruct'        # used by jekyll-twitter-plugin
    # gem 'terser'         # used by jekyll-terser
    # gem 'unicode_utils' -- should be already installed by jekyll
    # gem 'webrick' -- should be already installed by jekyll
end

# Gems for al-folio plugins
group :al_folio_plugins do
    gem 'al_folio_core', '= 1.0.15'
    gem 'al_icons', '= 1.0.0'
    gem 'al_folio_cv', '= 1.0.2'
    gem 'al_folio_distill', '= 1.0.3'
    gem 'al_folio_upgrade', '= 1.0.3'
    gem 'al_folio_bootstrap_compat', '= 1.0.0'
    gem 'al_cookie', '= 1.0.1'

    gem 'al_analytics', '= 1.0.2'
    # Upstream PR #6 allows Active Support 8 but is not in the published gem.
    gem 'al_citations', '= 1.0.1',
        git: 'https://github.com/al-org-dev/al-citations.git',
        ref: 'ef8ab02fbd4f1383d5126616be02afd985f3b355'
    gem 'al_ext_posts', '= 1.0.3'
    gem 'al_img_tools', '= 1.0.3'
    gem 'al_search', '= 1.0.3'
    gem 'al_charts', '= 1.0.1'
    gem 'al_math', '= 1.0.2'
    gem 'al_comments', '= 1.0.0'
    gem 'al_newsletter', '= 1.0.0'

    gem 'al_email_protect', '= 1.0.1'
    gem 'al_marimo', '= 1.0.0'
    gem 'al_rtl', '= 1.0.0'
end
