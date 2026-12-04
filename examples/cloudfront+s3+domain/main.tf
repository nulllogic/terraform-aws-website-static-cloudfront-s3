#------------------------------------------------------------------------------
# CloudFront + S3 + Domain
# -- example.com, with www.example.com redirected to it
#------------------------------------------------------------------------------
module "website-static-cloudfront-s3" {
  source = "../../"

  zone_name = "example.com"

  sites = {
    main = {
      domain       = "example.com"
      www_redirect = true
      txt_records  = ["v=spf1 -all"]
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
