# Upgrading

## 0.x → 1.0

1.0 turns the module from "one site per module call" into "many sites per module call".
Every site gets its own S3 bucket, CloudFront distribution, cache policies, request
handler function and security headers. All sites share one Route53 zone and one certificate.

### 1. Rewrite the module block

| 0.x                                   | 1.0                                                          |
|---------------------------------------|--------------------------------------------------------------|
| `route53.domain`                      | `zone_name` **and** `sites.main.domain`                      |
| (implicit `www.` alias + redirect)    | `sites.main.www_redirect = true`                             |
| `route53.txt_record_multiple`         | `sites.main.txt_records`                                     |
| `s3.bucket`                           | `sites.main.s3.bucket`                                       |
| `enable.s3.index_html`                | `sites.main.s3.index_html` (now defaults to `false`)         |
| `cloudfront.root.default_object`      | `sites.main.cloudfront.default_root_object`                  |
| `cloudfront.root.price_class`         | `sites.main.cloudfront.price_class`                          |
| `cloudfront.cache_behavior.*_ttl`     | `sites.main.cloudfront.cache.*_ttl` (0.x ignored these!)     |
| `cloudfront.content_security_policy`  | `sites.main.headers.content_security_policy`                 |
| `custom_error_responses`              | `sites.main.cloudfront.custom_error_responses`               |
| `ordered_cache_behavior`              | removed (was never used)                                     |

Before:

```hcl
module "website" {
  source  = "nulllogic/website-static-cloudfront-s3/aws"
  version = "0.6.39"

  s3      = { bucket = "example.com" }
  route53 = { domain = "example.com", txt_record_multiple = ["v=spf1 -all"] }
  cloudfront = {
    root                    = { default_object = "index.html", price_class = "PriceClass_200" }
    cache_behavior          = { min_ttl = 0, max_ttl = 0, default_ttl = 0 }
    content_security_policy = "default-src 'self'"
  }
  # ...providers, tags
}
```

After:

```hcl
module "website" {
  source  = "nulllogic/website-static-cloudfront-s3/aws"
  version = "~> 1.0"

  zone_name = "example.com"

  sites = {
    main = {                      # <- must be "main", see step 2
      domain       = "example.com"
      www_redirect = true         # 0.x always did this
      txt_records  = ["v=spf1 -all"]
      s3           = { bucket = "example.com" }
      headers      = { content_security_policy = "default-src 'self'" }
    }
  }
  # ...providers, tags
}
```

### 2. Keep the key `main`

The module ships `moved` blocks that map every 0.x resource to the site keyed `main`,
so `terraform plan` shows in-place updates and no replacements for the existing
bucket, distribution, OAC, policies, function and DNS records.

If you use another key, the plan will want to **destroy** the old site. Either rename the
key to `main`, or move the state yourself before planning, e.g.:

```sh
terraform state mv 'module.website.aws_cloudfront_distribution.this["main"]' 'module.website.aws_cloudfront_distribution.this["blog"]'
```

### 3. Expected changes in the first plan

- **Certificate**: replaced (create-before-destroy) if it doesn't already cover
  `<zone>` + `*.<zone>`. Pre-0.6.39 certificates covered `<domain>` + `www.<domain>`.
- **Cache policies**: `Cache-Control` and `X-Powered-By` request headers are no
  longer part of the cache key. A browser reload (which sends `Cache-Control: max-age=0`)
  used to create a separate cache entry. The TTLs you set are now applied.
- **Request handler**: the www → apex redirect keeps the query string, and URIs with a
  dot in a *directory* name (`/v1.2/guide`) are now rewritten to `index.html` too.
- **Asset paths** (`/_astro/*`) now also get the security headers.
- **Bucket**: `force_destroy` now defaults to `false`.
- **Origin Shield**: off by default (0.x always enabled it). To keep it:
  `cloudfront.origin_shield = { enabled = true }`. The plan shows it being removed, but
  CloudFront keeps it on, and keeps billing for it. Turn it off once, after the apply, in
  the console (distribution → Origins → Edit → Origin Shield: No) or with the AWS CLI:

  ```sh
  ID=E123EXAMPLE   # see the module's cloudfront_ids output
  aws cloudfront get-distribution-config --id $ID > dist.json
  jq '.DistributionConfig | .Origins.Items[].OriginShield = {Enabled: false}' dist.json > config.json
  aws cloudfront update-distribution --id $ID --distribution-config file://config.json \
    --if-match "$(jq -r .ETag dist.json)"
  ```

  Check with `aws cloudfront get-distribution-config --id $ID --query
  'DistributionConfig.Origins.Items[].OriginShield'`. The next plan is then clean.
- **DNS**: new `AAAA` alias records (distributions were already IPv6-enabled).
- **Placeholder `index.html`**: 0.x uploaded it by default. 1.0 *forgets* it (a `removed`
  block with `destroy = false`), so your real `index.html` stays in the bucket.
- 0.x `random_string` helpers are destroyed. They are local-only values with no AWS effect.
- Sites **without** a domain get new names for their OAC, cache/headers policies and
  function (in-place renames, the function is re-created before the old one is deleted).

### 4. Requirements

Terraform `>= 1.7` (for the `removed` block) and AWS provider `>= 5.0`.
