locals {
  zone_enabled = var.zone_name != null

  # Hostnames served by each distribution.
  site_hostnames = {
    for key, site in var.sites : key => compact(distinct(concat(
      site.domain != null ? [site.domain] : [],
      site.www_redirect ? ["www.${site.domain}"] : [],
      site.aliases,
    )))
  }

  # Every hostname, used for certificate SANs, alias records and CORS.
  all_hostnames = distinct(flatten(values(local.site_hostnames)))

  sites = {
    for key, site in var.sites : key => merge(site, {
      key       = key
      hostnames = local.site_hostnames[key]

      # Viewer-request function only when there is something for it to do.
      needs_function = site.www_redirect || site.cloudfront.index_rewrite

      # Separate cache behavior + policy for build assets only when paths are given.
      has_assets_cache = length(site.cloudfront.assets_cache.path_patterns) > 0

      cors_origins = site.cors == null ? [] : (
        contains(site.cors.allowed_origins, "*") ? ["*"] : distinct(concat(
          site.cors.allow_module_sites ? [for h in local.all_hostnames : "https://${h}"] : [],
          site.cors.allowed_origins,
        ))
      )

      # Base for globally unique AWS resource names (CloudFront policies, functions, OAC).
      # Sites with a domain keep the 0.x naming, so upgrades don't rename anything.
      name_base = site.domain != null ? replace(site.domain, ".", "_") : "${key}_${random_string.suffix.result}"
      oac_name  = site.domain != null ? "OAC_${site.domain}" : "OAC_${key}_${random_string.suffix.result}"
      bucket    = coalesce(site.s3.bucket, "s3-bucket-${random_uuid.bucket[key].result}")
      tags      = merge(var.tags, site.tags)
    })
  }

  sites_with_domain = { for k, s in local.sites : k => s if s.domain != null }

  # Hostnames neither equal to the zone apex nor exactly one label below it
  # are not covered by "*.<zone>" and must be added to the certificate explicitly.
  uncovered_hostnames = local.zone_enabled ? [
    for h in local.all_hostnames : h
    if h != var.zone_name && !can(regex("^[^.]+\\.${replace(var.zone_name, ".", "\\.")}$", h))
  ] : []

  create_certificate = local.zone_enabled && var.certificate_arn == null && length(local.all_hostnames) > 0
  has_certificate    = var.certificate_arn != null || local.create_certificate # known at plan time
  certificate_arn    = var.certificate_arn != null ? var.certificate_arn : (local.create_certificate ? aws_acm_certificate_validation.cert[0].certificate_arn : null)

  # One A + AAAA alias per hostname, except www.* which keeps its 0.x CNAME.
  # The site's own domain is keyed by the site key ("main"), extra aliases by "main:<alias>".
  alias_records = merge(
    { for k, s in local.sites_with_domain : k => { site = k, name = s.domain } },
    merge([
      for k, s in local.sites_with_domain : {
        for h in s.aliases : "${k}:${h}" => { site = k, name = h }
      }
    ]...),
  )
}

// Suffix for resource names of sites without a domain.
//
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}
