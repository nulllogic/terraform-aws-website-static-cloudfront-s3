# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0]

Breaking release: one module call now manages many sites. See [UPGRADING.md](UPGRADING.md).

### Added

- `sites` map: each site (e.g. `main`, `docs`) gets its own bucket, distribution, cache
  policies, request handler and security headers.
- `zone_name`: Route53 zone shared by all sites; site domains can be any host inside it.
- `certificate_arn`: reuse an existing ACM certificate instead of issuing one.
- Certificate SANs automatically include hostnames not covered by `*.<zone>`.
- Per-site `www_redirect`, `aliases`, `txt_records`, cache TTLs, asset path patterns,
  origin shield, CSP, frame/referrer/permissions policies, HSTS and custom headers.
- Per-site `cors`: CORS headers added at the edge; `allow_module_sites` allows every
  site hostname, so a shared CDN site (`cdn.<zone>`) works for all sites.
- The request handler function and the asset cache policy are only created when used
  (`index_rewrite`/`www_redirect`, non-empty `assets_cache.path_patterns`).
- `AAAA` alias records.
- Outputs `sites`, `cloudfront_ids`, `bucket_names`, `certificate_arn`, `zone_id`.
- `moved` blocks: the 0.x site upgrades in place as `sites.main`.
- `examples/multi-site`.

### Changed

- Every resource uses the `aws.main` / `aws.acm_provider` aliases (0.x relied on an
  implicit default `aws` provider for most resources).
- Cache TTL settings are applied (0.x hardcoded 3600/86400).
- Request headers are no longer part of the cache key.
- www redirect keeps the query string; index rewriting checks only the last path segment.
- Placeholder `index.html` is off by default.
- `force_destroy` on buckets defaults to `false`.
- Origin Shield is off by default (0.x always enabled it in eu-west-1); opt in with
  `cloudfront.origin_shield.enabled = true`.
- Requires Terraform >= 1.7 and AWS provider >= 5.0; `random` is no longer pinned.
- One ACM validation record per name (apex and wildcard shared a record before).

### Removed

- Variables `enable`, `s3`, `route53`, `cloudfront`, `custom_error_responses`,
  `ordered_cache_behavior` (moved into `sites`).
- Outputs `bucket_name`, `cloudfront_id`, `cloudfront_url` (see `sites`, `cloudfront_ids`).

## [0.0.2] - 2014-07-10

### Added

- Work in progress

## [0.0.67] - 26-12-2023

### Added

- Basic architecture
- Readme
- Changelog

[unreleased]: https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/compare/v0.6.39...v1.0.0
[0.0.67]: https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/compare/v0.0.66...v0.0.67
