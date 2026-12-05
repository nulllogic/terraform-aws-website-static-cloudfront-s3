#------------------------------------------------------------------------------
# Multiple sites in one zone
# -- example.com (+ www redirect) and docs.example.com, each with its own
# -- bucket, distribution, cache TTLs and security headers, sharing one
# -- certificate ("example.com" + "*.example.com").
#------------------------------------------------------------------------------
module "website-static-cloudfront-s3" {
  source = "../../"

  zone_name = "example.com"

  sites = {
    main = {
      domain       = "example.com"
      www_redirect = true

      s3 = {
        bucket = "example.com"
      }

      cloudfront = {
        default_cache_policy = "html"
        cache_rules = [
          { path_pattern = "/_astro/*", cache_policy = "astro-assets" },
        ]
        assets_cache = { path_patterns = [] }
      }

      headers = {
        content_security_policy = "default-src 'self'; img-src * data:; frame-ancestors 'none'; object-src 'none'"
      }
    }

    docs = {
      domain = "docs.example.com"

      s3 = {
        bucket = "docs.example.com"
      }

      cloudfront = {
        price_class = "PriceClass_100"

        cache = {
          min_ttl     = 0
          default_ttl = 300
          max_ttl     = 3600
        }
      }

      headers = {
        content_security_policy = "default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; frame-ancestors 'none'; object-src 'none'"
        frame_option            = "SAMEORIGIN"
        custom = {
          "X-Robots-Tag" = "noindex"
        }
      }
    }

    # Shared CDN for versioned files (fonts, images, video) used by the sites above.
    cdn = {
      domain = "cdn.example.com"
      s3     = { bucket = "cdn.example.com" }
      cors   = { allow_module_sites = true } # https://example.com, https://www.example.com, https://docs.example.com, ...

      cloudfront = {
        index_rewrite          = false
        cache                  = { min_ttl = 0, default_ttl = 31536000, max_ttl = 31536000 }
        assets_cache           = { path_patterns = [] }
        custom_error_responses = []
      }

      headers = {
        content_security_policy = "default-src 'none'; img-src 'self' data:; media-src 'self'; style-src 'unsafe-inline'; frame-ancestors 'none'; sandbox"
        custom                  = { "Cross-Origin-Resource-Policy" = "cross-origin" }
      }
    }
  }

  providers = {
    aws.main         = aws.main
    aws.acm_provider = aws.acm_provider
  }

  tags = {
    Environment = "dev"
    Terraform   = "true"
  }
}

output "cloudfront_ids" {
  value = module.website-static-cloudfront-s3.cloudfront_ids
}

output "bucket_names" {
  value = module.website-static-cloudfront-s3.bucket_names
}
