output "sites" {
  description = "Per-site attributes, keyed like var.sites."
  value = {
    for k, s in local.sites : k => {
      domain                      = s.domain
      hostnames                   = s.hostnames
      url                         = "https://${s.domain != null ? s.domain : aws_cloudfront_distribution.this[k].domain_name}"
      bucket_id                   = aws_s3_bucket.this[k].id
      bucket_arn                  = aws_s3_bucket.this[k].arn
      bucket_regional_domain_name = aws_s3_bucket.this[k].bucket_regional_domain_name
      cloudfront_id               = aws_cloudfront_distribution.this[k].id
      cloudfront_arn              = aws_cloudfront_distribution.this[k].arn
      cloudfront_domain_name      = aws_cloudfront_distribution.this[k].domain_name
      cloudfront_hosted_zone_id   = aws_cloudfront_distribution.this[k].hosted_zone_id
      oac_id                      = aws_cloudfront_origin_access_control.this[k].id
      response_headers_policy_id  = aws_cloudfront_response_headers_policy.security[k].id
    }
  }
}

output "cloudfront_ids" {
  description = "CloudFront distribution IDs, keyed by site (handy for cache invalidation)."
  value       = { for k, d in aws_cloudfront_distribution.this : k => d.id }
}

output "bucket_names" {
  description = "S3 bucket names, keyed by site."
  value       = { for k, b in aws_s3_bucket.this : k => b.bucket }
}

output "cache_policy_ids" {
  description = "Shared and managed cache policies in use: { <name> = <policy id> }."
  value       = local.cache_policy_ids
}

output "certificate_arn" {
  description = "ARN of the ACM certificate attached to the distributions (null without a zone)."
  value       = local.certificate_arn
}

output "zone_id" {
  description = "Route53 hosted zone ID (null without a zone)."
  value       = local.zone_enabled ? data.aws_route53_zone.zone[0].zone_id : null
}
