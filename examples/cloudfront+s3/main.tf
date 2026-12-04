#------------------------------------------------------------------------------
# CloudFront + S3
# -- one site served from its *.cloudfront.net address
#------------------------------------------------------------------------------
module "website-static-cloudfront-s3" {
  source = "../../"

  sites = {
    main = {
      s3 = {
        index_html = true # placeholder page, so there is something to see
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

output "url" {
  value = module.website-static-cloudfront-s3.sites["main"].url
}
