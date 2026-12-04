#------------------------------------------------------------------------------
# S3 bucket configuration
#------------------------------------------------------------------------------

// Random suffix for sites without an explicit bucket name
//
resource "random_uuid" "bucket" {
  for_each = var.sites
}

resource "aws_s3_bucket" "this" {
  for_each = local.sites
  provider = aws.main

  bucket        = each.value.bucket
  force_destroy = each.value.s3.force_destroy

  tags = each.value.tags
}

// Make S3 bucket private
// -- only CloudFront (through OAC) reads from it
//
resource "aws_s3_bucket_public_access_block" "this" {
  for_each = local.sites
  provider = aws.main

  bucket = aws_s3_bucket.this[each.key].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

// Bucket ownership
//
resource "aws_s3_bucket_ownership_controls" "this" {
  for_each = local.sites
  provider = aws.main

  bucket = aws_s3_bucket.this[each.key].id

  rule {
    object_ownership = "BucketOwnerPreferred"
  }
}

// Bucket policy
// -- allow GetObject only to this site's CloudFront distribution
//
data "aws_iam_policy_document" "bucket" {
  for_each = local.sites
  provider = aws.main

  statement {
    sid       = "CloudFront_Access"
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.this[each.key].arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.this[each.key].arn]
    }
  }
}

resource "aws_s3_bucket_policy" "this" {
  for_each = local.sites
  provider = aws.main

  bucket = aws_s3_bucket.this[each.key].id
  policy = data.aws_iam_policy_document.bucket[each.key].json

  depends_on = [aws_s3_bucket_public_access_block.this]
}

// Placeholder index.html
// -- off by default: it would overwrite your real index.html on every apply
//
resource "aws_s3_object" "placeholder_index" {
  for_each = { for k, s in local.sites : k => s if s.s3.index_html }
  provider = aws.main

  bucket       = aws_s3_bucket.this[each.key].bucket
  key          = "index.html"
  content_type = "text/html"
  content      = <<-EOF
    <!DOCTYPE html>
    <html lang="en">
      <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>${coalesce(each.value.domain, each.key)}</title>
      </head>
      <body>
        <main>
          <h1>Welcome to ${coalesce(each.value.domain, each.key)}</h1>
        </main>
      </body>
    </html>
  EOF
}
