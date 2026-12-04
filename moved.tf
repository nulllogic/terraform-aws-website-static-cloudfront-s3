#------------------------------------------------------------------------------
# Upgrade path from 0.x
# -- 0.x managed a single site. Its resources move to the site keyed "main",
# -- so name your existing site "main" in var.sites and the upgrade plans
# -- in-place changes only. See UPGRADING.md.
#------------------------------------------------------------------------------

moved {
  from = random_uuid.uuid
  to   = random_uuid.bucket["main"]
}

moved {
  from = aws_s3_bucket.main
  to   = aws_s3_bucket.this["main"]
}

moved {
  from = aws_s3_bucket_public_access_block.main
  to   = aws_s3_bucket_public_access_block.this["main"]
}

moved {
  from = aws_s3_bucket_policy.main
  to   = aws_s3_bucket_policy.this["main"]
}

moved {
  from = aws_s3_bucket_ownership_controls.main
  to   = aws_s3_bucket_ownership_controls.this["main"]
}

moved {
  from = aws_cloudfront_origin_access_control.oac
  to   = aws_cloudfront_origin_access_control.this["main"]
}

moved {
  from = aws_cloudfront_distribution.cloudfront
  to   = aws_cloudfront_distribution.this["main"]
}

moved {
  from = aws_cloudfront_cache_policy.astro_cache_policy
  to   = aws_cloudfront_cache_policy.assets["main"]
}

moved {
  from = aws_cloudfront_cache_policy.default_caching
  to   = aws_cloudfront_cache_policy.default["main"]
}

moved {
  from = aws_cloudfront_function.request_handler
  to   = aws_cloudfront_function.request_handler["main"]
}

moved {
  from = aws_cloudfront_response_headers_policy.security
  to   = aws_cloudfront_response_headers_policy.security["main"]
}

moved {
  from = aws_route53_record.website[0]
  to   = aws_route53_record.a["main"]
}

moved {
  from = aws_route53_record.www[0]
  to   = aws_route53_record.www["main"]
}

moved {
  from = aws_route53_record.txt_record_multiple[0]
  to   = aws_route53_record.txt["main"]
}

// 0.x uploaded a placeholder index.html by default. Forget it instead of
// deleting it: by now that key usually holds the real site's index.html.
removed {
  from = aws_s3_object.index

  lifecycle {
    destroy = false
  }
}
