type: Fixed

**`site.build_meta` writes `robots.txt` for a site at the root of its host**: the field `Meta.root_domain` is gone. A site at `https://app.example/` now gets `robots.txt`, which names its sitemap, and its `favicon.ico`. Before, `meta_default` turned them off, so no program site published them.