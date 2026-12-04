#------------------------------------------------------------------------------
# Route53 configuration
#------------------------------------------------------------------------------

data "aws_route53_zone" "zone" {
  count        = local.zone_enabled ? 1 : 0
  provider     = aws.main
  name         = var.zone_name
  private_zone = false
}

resource "aws_route53_record" "a" {
  for_each = local.alias_records
  provider = aws.main

  zone_id = data.aws_route53_zone.zone[0].zone_id
  name    = each.value.name
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.this[each.value.site].domain_name
    zone_id                = aws_cloudfront_distribution.this[each.value.site].hosted_zone_id
    evaluate_target_health = true
  }
}

resource "aws_route53_record" "aaaa" {
  for_each = local.alias_records
  provider = aws.main

  zone_id = data.aws_route53_zone.zone[0].zone_id
  name    = each.value.name
  type    = "AAAA"

  alias {
    name                   = aws_cloudfront_distribution.this[each.value.site].domain_name
    zone_id                = aws_cloudfront_distribution.this[each.value.site].hosted_zone_id
    evaluate_target_health = true
  }
}

resource "aws_route53_record" "www" {
  for_each = { for k, s in local.sites_with_domain : k => s if s.www_redirect }
  provider = aws.main

  zone_id = data.aws_route53_zone.zone[0].zone_id
  name    = "www.${each.value.domain}"
  type    = "CNAME"
  ttl     = 300

  records = [each.value.domain]
}

resource "aws_route53_record" "txt" {
  for_each = { for k, s in local.sites_with_domain : k => s if length(s.txt_records) > 0 }
  provider = aws.main

  zone_id = data.aws_route53_zone.zone[0].zone_id
  name    = each.value.domain
  type    = "TXT"
  ttl     = 300

  records = each.value.txt_records
}
