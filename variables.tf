#------------------------------------------------------------------------------
# Shared settings
#------------------------------------------------------------------------------

variable "zone_name" {
  description = <<-EOT
    Route53 public hosted zone that every site domain lives in, e.g. "example.com".
    Leave null to serve sites from their *.cloudfront.net address only.
  EOT
  type        = string
  default     = null
}

variable "certificate_arn" {
  description = <<-EOT
    ARN of an existing ACM certificate (us-east-1) to attach to every site.
    Leave null to let the module issue one for the zone apex and "*.<zone_name>",
    plus any hostname the wildcard does not cover (e.g. "www.docs.example.com").
  EOT
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags added to every resource that supports them."
  type        = map(string)
  default     = {}
}

#------------------------------------------------------------------------------
# Sites
#------------------------------------------------------------------------------

variable "sites" {
  description = <<-EOT
    Static sites to create, keyed by a short stable name (e.g. "main", "docs").
    Each site gets its own S3 bucket, CloudFront distribution, cache policies,
    request handler function and response headers policy.

    The key is part of Terraform resource addresses: renaming it recreates the site.
    Name your existing site "main" when upgrading from 0.x (see UPGRADING.md).
  EOT

  type = map(object({
    # Fully qualified hostname, e.g. "example.com" or "docs.example.com". Must be inside zone_name.
    domain = optional(string)

    # Also serve "www.<domain>" and 301-redirect it to "<domain>".
    www_redirect = optional(bool, false)

    # Extra hostnames for the distribution. They get A/AAAA alias records and are covered by the certificate.
    aliases = optional(list(string), [])

    # TXT record values set on <domain> (SPF, site verification, ...).
    txt_records = optional(list(string), [])

    s3 = optional(object({
      bucket        = optional(string) # null => "s3-bucket-<uuid>"
      force_destroy = optional(bool, false)
      index_html    = optional(bool, false) # upload a placeholder index.html
    }), {})

    cloudfront = optional(object({
      default_root_object = optional(string, "index.html")
      price_class         = optional(string, "PriceClass_200")
      http_version        = optional(string, "http2and3")

      # Off by default: Origin Shield is billed per request and rarely pays off for static sites.
      origin_shield = optional(object({
        enabled = optional(bool, false)
        region  = optional(string, "eu-west-1")
      }), {})

      # Rewrite "/path/" and "/path" to "/path/index.html" in the viewer-request function.
      index_rewrite = optional(bool, true)

      # TTLs for everything except the asset paths below.
      cache = optional(object({
        min_ttl     = optional(number, 3600)
        default_ttl = optional(number, 3600)
        max_ttl     = optional(number, 86400)
      }), {})

      # Fingerprinted build assets (Astro emits "/_astro/*" by default).
      assets_cache = optional(object({
        path_patterns = optional(list(string), ["/_astro/*"])
        min_ttl       = optional(number, 3600)
        default_ttl   = optional(number, 3600)
        max_ttl       = optional(number, 86400)
      }), {})

      custom_error_responses = optional(list(object({
        error_code            = number
        response_page_path    = optional(string)
        response_code         = optional(number)
        error_caching_min_ttl = optional(number, 10)
        })), [
        { error_code = 403, response_page_path = "/404.html", response_code = 404, error_caching_min_ttl = 10 },
        { error_code = 404, response_page_path = "/404.html", response_code = 404, error_caching_min_ttl = 10 },
      ])
    }), {})

    headers = optional(object({
      content_security_policy = optional(string, "frame-ancestors 'none'; default-src 'none'; img-src *; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'; object-src 'none'")
      frame_option            = optional(string, "DENY")
      referrer_policy         = optional(string, "strict-origin-when-cross-origin")
      permissions_policy      = optional(string, "geolocation=()")

      hsts = optional(object({
        max_age_sec        = optional(number, 63072000)
        include_subdomains = optional(bool, true)
        preload            = optional(bool, true)
      }), {})

      # Extra response headers: { "X-Header" = "value" }.
      custom = optional(map(string), {})

      server_timing_sampling_rate = optional(number, 50)
    }), {})

    # Cross-origin access for fonts, fetch() and module scripts served by this site
    # (typically a shared CDN). CloudFront adds the CORS headers per request at the
    # edge, so the cache is not split by Origin. null = no CORS headers.
    cors = optional(object({
      # Allow "https://<hostname>" of every site in var.sites (new sites are added automatically).
      allow_module_sites = optional(bool, true)
      # Extra origins, e.g. ["https://example.org", "http://localhost:4321"], or ["*"] for anyone.
      allowed_origins = optional(list(string), [])
      # Simple requests only (fonts, images, media, plain fetch): preflight OPTIONS isn't forwarded.
      allowed_methods = optional(list(string), ["GET", "HEAD"])
      allowed_headers = optional(list(string), ["*"])
      expose_headers  = optional(list(string), [])
      max_age_sec     = optional(number, 86400)
    }))

    tags = optional(map(string), {})
  }))

  default = {
    main = {}
  }

  validation {
    condition     = length(var.sites) > 0
    error_message = "Define at least one site in var.sites."
  }

  validation {
    condition = alltrue([
      for k, s in var.sites : can(regex("^[A-Za-z0-9_-]+$", k))
    ])
    error_message = "Site keys may contain only letters, digits, '-' and '_'."
  }

  validation {
    condition = alltrue(flatten([
      for s in var.sites : s.cors == null ? [] : [
        for o in s.cors.allowed_origins : o == "*" || can(regex("^https?://[^/]+$", o))
      ]
    ]))
    error_message = "cors.allowed_origins entries must look like \"https://example.org\" (scheme + host, no path) or be \"*\"."
  }

  validation {
    condition = alltrue([
      for s in var.sites : !s.www_redirect || s.domain != null
    ])
    error_message = "www_redirect needs a domain."
  }
}
