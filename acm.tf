#------------------------------------------------------------------------------
# Certificate configuration
# -- One certificate shared by every site: "<zone>", "*.<zone>" and any
# -- hostname the wildcard doesn't cover (e.g. "www.docs.<zone>").
#------------------------------------------------------------------------------

resource "aws_acm_certificate" "cert" {
  count    = local.create_certificate ? 1 : 0
  provider = aws.acm_provider

  domain_name               = var.zone_name
  validation_method         = "DNS"
  subject_alternative_names = distinct(concat([var.zone_name, "*.${var.zone_name}"], local.uncovered_hostnames))

  tags = var.tags

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_route53_record" "cert_validation" {
  provider = aws.main

  # "example.com" and "*.example.com" share one validation record: group them under one key.
  for_each = local.create_certificate ? {
    for dvo in aws_acm_certificate.cert[0].domain_validation_options : trimprefix(dvo.domain_name, "*.") => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }...
  } : {}

  allow_overwrite = true
  name            = each.value[0].name
  records         = [each.value[0].record]
  type            = each.value[0].type
  zone_id         = data.aws_route53_zone.zone[0].zone_id
  ttl             = 60
}

resource "aws_acm_certificate_validation" "cert" {
  count    = local.create_certificate ? 1 : 0
  provider = aws.acm_provider

  certificate_arn         = aws_acm_certificate.cert[0].arn
  validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]
}
