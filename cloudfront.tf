#------------------------------------------------------------------------------
# CloudFront configuration (one distribution per site)
#------------------------------------------------------------------------------

// CloudFront OAC (origin access control)
// -- AWS recommends OAC over the legacy OAI
// -- https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/private-content-restricting-access-to-s3.html
resource "aws_cloudfront_origin_access_control" "this" {
  for_each = local.sites
  provider = aws.main

  name                              = each.value.oac_name
  description                       = "CloudFront Origin Access Control"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "this" {
  for_each = local.sites
  provider = aws.main

  enabled             = true
  is_ipv6_enabled     = true
  default_root_object = each.value.cloudfront.default_root_object
  aliases             = local.has_certificate ? each.value.hostnames : []
  http_version        = each.value.cloudfront.http_version
  price_class         = each.value.cloudfront.price_class

  origin {
    domain_name              = aws_s3_bucket.this[each.key].bucket_regional_domain_name
    origin_id                = aws_s3_bucket.this[each.key].bucket
    origin_access_control_id = aws_cloudfront_origin_access_control.this[each.key].id

    // Only sent when enabled: the provider does not keep a disabled block in
    // state, so sending one gives a diff on every plan. Leaving it out does not
    // turn off Origin Shield that is already on: see UPGRADING.md.
    dynamic "origin_shield" {
      for_each = each.value.cloudfront.origin_shield.enabled ? [each.value.cloudfront.origin_shield] : []
      content {
        enabled              = true
        origin_shield_region = origin_shield.value.region
      }
    }
  }

  // Path-based cache rules, in the order given (first match wins)
  dynamic "ordered_cache_behavior" {
    for_each = each.value.cloudfront.cache_rules
    content {
      target_origin_id = aws_s3_bucket.this[each.key].bucket
      path_pattern     = ordered_cache_behavior.value.path_pattern

      allowed_methods = ["GET", "HEAD"]
      cached_methods  = ["GET", "HEAD"]

      cache_policy_id            = local.cache_policy_ids[ordered_cache_behavior.value.cache_policy]
      response_headers_policy_id = aws_cloudfront_response_headers_policy.security[each.key].id
      viewer_protocol_policy     = "redirect-to-https"
      compress                   = ordered_cache_behavior.value.compress

      dynamic "function_association" {
        for_each = ordered_cache_behavior.value.index_rewrite ? [aws_cloudfront_function.request_handler[each.key].arn] : []
        content {
          event_type   = "viewer-request"
          function_arn = function_association.value
        }
      }
    }
  }

  // 1.0 asset rule (after cache_rules)
  dynamic "ordered_cache_behavior" {
    for_each = each.value.cloudfront.assets_cache.path_patterns
    content {
      target_origin_id = aws_s3_bucket.this[each.key].bucket
      path_pattern     = ordered_cache_behavior.value

      allowed_methods = ["GET", "HEAD"]
      cached_methods  = ["GET", "HEAD"]

      cache_policy_id            = aws_cloudfront_cache_policy.assets[each.key].id
      response_headers_policy_id = aws_cloudfront_response_headers_policy.security[each.key].id
      viewer_protocol_policy     = "redirect-to-https"
      compress                   = true
    }
  }

  default_cache_behavior {
    target_origin_id = aws_s3_bucket.this[each.key].bucket
    cache_policy_id = (each.value.has_own_default_policy
      ? aws_cloudfront_cache_policy.default[each.key].id
    : local.cache_policy_ids[each.value.cloudfront.default_cache_policy])

    response_headers_policy_id = aws_cloudfront_response_headers_policy.security[each.key].id

    allowed_methods = ["GET", "HEAD"]
    cached_methods  = ["GET", "HEAD"]
    compress        = true

    dynamic "function_association" {
      for_each = each.value.needs_function ? [aws_cloudfront_function.request_handler[each.key].arn] : []
      content {
        event_type   = "viewer-request"
        function_arn = function_association.value
      }
    }

    viewer_protocol_policy = "redirect-to-https"
  }

  viewer_certificate {
    cloudfront_default_certificate = !local.has_certificate
    acm_certificate_arn            = local.certificate_arn
    ssl_support_method             = local.has_certificate ? "sni-only" : null
    minimum_protocol_version       = "TLSv1.2_2021"
  }

  dynamic "custom_error_response" {
    for_each = each.value.cloudfront.custom_error_responses
    content {
      error_code            = custom_error_response.value.error_code
      response_page_path    = custom_error_response.value.response_page_path
      response_code         = custom_error_response.value.response_code
      error_caching_min_ttl = custom_error_response.value.error_caching_min_ttl
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  tags = each.value.tags

  lifecycle {
    precondition {
      condition     = each.value.domain == null || local.zone_enabled
      error_message = "Site \"${each.key}\" has a domain, so var.zone_name must be set."
    }
    precondition {
      condition = !local.zone_enabled || alltrue([
        for h in each.value.hostnames : h == var.zone_name || endswith(h, ".${var.zone_name}")
      ])
      error_message = "Every hostname of site \"${each.key}\" must be inside zone ${coalesce(var.zone_name, "-")}."
    }
    precondition {
      condition     = length(local.unknown_cache_policies) == 0
      error_message = "Unknown cache policy name(s): ${join(", ", local.unknown_cache_policies)}. Use a key of var.cache_policies, \"astro-assets\", \"html\" or a \"Managed-*\" AWS policy."
    }
    precondition {
      condition     = length(each.value.cloudfront.cache_rules) + length(each.value.cloudfront.assets_cache.path_patterns) <= 25
      error_message = "Site \"${each.key}\" has more than 25 cache rules (CloudFront limit)."
    }
    precondition {
      condition     = !anytrue([for r in each.value.cloudfront.cache_rules : r.index_rewrite]) || each.value.needs_function
      error_message = "Site \"${each.key}\": cache_rules with index_rewrite need cloudfront.index_rewrite = true."
    }
  }
}

// Shared cache policies (var.cache_policies + built-in presets), only the ones in use
//
resource "aws_cloudfront_cache_policy" "shared" {
  for_each = local.shared_cache_policies
  provider = aws.main

  name    = "${local.cache_policy_prefix}_${replace(each.key, "-", "_")}"
  comment = each.value.comment

  min_ttl     = each.value.min_ttl
  default_ttl = each.value.default_ttl
  max_ttl     = each.value.max_ttl

  parameters_in_cache_key_and_forwarded_to_origin {
    cookies_config {
      cookie_behavior = "none"
    }

    headers_config {
      header_behavior = "none"
    }

    query_strings_config {
      query_string_behavior = "none"
    }

    enable_accept_encoding_gzip   = true
    enable_accept_encoding_brotli = true
  }

  // A distribution must drop a policy before the policy can be deleted:
  // this makes Terraform update distributions first, then delete.
  lifecycle {
    create_before_destroy = true
  }
}

// AWS managed cache policies referenced as "Managed-*"
//
data "aws_cloudfront_cache_policy" "managed" {
  for_each = local.managed_cache_policies
  provider = aws.main

  name = each.key
}

// Cache policy for fingerprinted build assets
//
resource "aws_cloudfront_cache_policy" "assets" {
  for_each = { for k, s in local.sites : k => s if s.has_assets_cache }
  provider = aws.main

  name    = "cache_images_policy_${each.value.name_base}"
  comment = "Caching policy for build assets"

  min_ttl     = each.value.cloudfront.assets_cache.min_ttl
  default_ttl = each.value.cloudfront.assets_cache.default_ttl
  max_ttl     = each.value.cloudfront.assets_cache.max_ttl

  parameters_in_cache_key_and_forwarded_to_origin {
    cookies_config {
      cookie_behavior = "none"
    }

    headers_config {
      header_behavior = "none"
    }

    query_strings_config {
      query_string_behavior = "none"
    }

    enable_accept_encoding_gzip   = true
    enable_accept_encoding_brotli = true
  }

  // A distribution must drop a policy before the policy can be deleted:
  // this makes Terraform update distributions first, then delete.
  lifecycle {
    create_before_destroy = true
  }

}

// Cache policy for everything else
//
resource "aws_cloudfront_cache_policy" "default" {
  for_each = { for k, s in local.sites : k => s if s.has_own_default_policy }
  provider = aws.main

  name = "cache_policy_${each.value.name_base}"

  min_ttl     = each.value.cloudfront.cache.min_ttl
  default_ttl = each.value.cloudfront.cache.default_ttl
  max_ttl     = each.value.cloudfront.cache.max_ttl

  parameters_in_cache_key_and_forwarded_to_origin {
    cookies_config {
      cookie_behavior = "none"
    }

    headers_config {
      header_behavior = "none"
    }

    query_strings_config {
      query_string_behavior = "none"
    }

    enable_accept_encoding_gzip   = true
    enable_accept_encoding_brotli = true
  }

  // A distribution must drop a policy before the policy can be deleted:
  // this makes Terraform update distributions first, then delete.
  lifecycle {
    create_before_destroy = true
  }

}

// Viewer-request function: www => apex redirect and index.html rewriting
//
resource "aws_cloudfront_function" "request_handler" {
  for_each = { for k, s in local.sites : k => s if s.needs_function }
  provider = aws.main

  name    = "RH_${each.value.name_base}"
  runtime = "cloudfront-js-2.0"
  comment = "AWS CloudFront edge function requests handler"
  publish = true

  code = templatefile("${path.module}/templates/request-handler.js.tftpl", {
    www_redirect  = each.value.www_redirect
    index_rewrite = each.value.cloudfront.index_rewrite
  })

  lifecycle {
    create_before_destroy = true
  }
}

// Security response headers
//
resource "aws_cloudfront_response_headers_policy" "security" {
  for_each = local.sites
  provider = aws.main

  name    = "RHP_${each.value.name_base}"
  comment = "CloudFront Security Headers Policy configuration"

  custom_headers_config {
    items {
      header   = "permissions-policy"
      override = true
      value    = each.value.headers.permissions_policy
    }

    items {
      header   = "X-Permitted-Cross-Domain-Policies"
      override = true
      value    = "none"
    }

    items {
      header   = "X-Powered-By"
      override = true
      value    = "Passion & Agression"
    }

    dynamic "items" {
      for_each = each.value.headers.custom
      content {
        header   = items.key
        value    = items.value
        override = true
      }
    }
  }

  dynamic "cors_config" {
    for_each = each.value.cors != null ? [each.value.cors] : []
    content {
      access_control_allow_credentials = false
      origin_override                  = true
      access_control_max_age_sec       = cors_config.value.max_age_sec

      access_control_allow_origins {
        items = each.value.cors_origins
      }

      access_control_allow_methods {
        items = cors_config.value.allowed_methods
      }

      access_control_allow_headers {
        items = cors_config.value.allowed_headers
      }

      dynamic "access_control_expose_headers" {
        for_each = length(cors_config.value.expose_headers) > 0 ? [cors_config.value.expose_headers] : []
        content {
          items = access_control_expose_headers.value
        }
      }
    }
  }

  security_headers_config {
    content_type_options {
      override = true
    }

    frame_options {
      frame_option = each.value.headers.frame_option
      override     = true
    }

    xss_protection {
      mode_block = true
      protection = true
      override   = true
    }

    strict_transport_security {
      access_control_max_age_sec = each.value.headers.hsts.max_age_sec
      include_subdomains         = each.value.headers.hsts.include_subdomains
      preload                    = each.value.headers.hsts.preload
      override                   = true
    }

    content_security_policy {
      content_security_policy = each.value.headers.content_security_policy
      override                = true
    }

    referrer_policy {
      referrer_policy = each.value.headers.referrer_policy
      override        = true
    }
  }

  server_timing_headers_config {
    enabled       = each.value.headers.server_timing_sampling_rate > 0
    sampling_rate = each.value.headers.server_timing_sampling_rate
  }

}
