### CloudFront + S3 + Domain

`example.com` (with `www.example.com` redirected to it) from a Route53 zone, with an ACM certificate issued for `example.com` + `*.example.com`.
See [main.tf](main.tf) and [provider.tf](provider.tf).
