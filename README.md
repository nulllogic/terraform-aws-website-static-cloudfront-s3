# Terraform AWS static website module

<p>
   <a href="#">
       <img alt="Logo" src="https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/raw/master/.imgs/header.png" />
   </a>
</p>

<!-- Badges -->
<p>
  <a href="https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/graphs/contributors">
    <img src="https://img.shields.io/github/contributors/nulllogic/terraform-aws-website-static-cloudfront-s3" alt="contributors" />
  </a>
  <a href="">
    <img src="https://img.shields.io/github/last-commit/nulllogic/terraform-aws-website-static-cloudfront-s3" alt="last update" />
  </a>
  <a href="https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/network/members">
    <img src="https://img.shields.io/github/forks/nulllogic/terraform-aws-website-static-cloudfront-s3" alt="forks" />
  </a>
  <a href="https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/stargazers">
    <img src="https://img.shields.io/github/stars/nulllogic/terraform-aws-website-static-cloudfront-s3" alt="stars" />
  </a>
  <a href="https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/issues/">
    <img src="https://img.shields.io/github/issues/nulllogic/terraform-aws-website-static-cloudfront-s3" alt="open issues" />
  </a>
  <a href="https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/blob/master/LICENSE">
    <img src="https://img.shields.io/github/license/nulllogic/terraform-aws-website-static-cloudfront-s3" alt="license" />
  </a>
</p>

<p align="left">The main objective of this module is to leverage the power of AWS services, specifically CloudFront and S3, to host and deliver your static website efficiently and securely. By utilizing Terraform's infrastructure as code capabilities, this project streamlines the deployment process, making it easy for you to set up and manage your AWS static website.</p>

<p align="center">
  <a href="https://nulllogic.net/">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/raw/master/.imgs/logo.png">
      <img alt="NullLogic" src="https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/raw/master/.imgs/logo.png">
    </picture>
  </a>
</p>

## ┌ Table of Contents ┐

- [Requirements](#-requirements-)
- [Key Features](#-key-features-)
- [Quick Start](#-quick-start-)
- [Module Examples](#-module-examples-)

<!-- Requirements -->
<a name="-requirements-" />

## ┌ Requirements ┐

<p>🗯️ <strong>Mandatory</strong></p>

1. 🐳 Docker ( [download](https://docs.docker.com/get-docker/) )
2. 🤖 AWS account + security keys ( [instruction](https://aws.amazon.com/blogs/security/wheres-my-secret-access-key/) )
   1. `aws_access_key_id`
   2. `aws_secret_access_key`

<p>💭️ <strong>Optional</strong></p>

1. Domain, located in [Amazon AWS Route53](https://aws.amazon.com/route53/)

<!-- Key Features -->
<a name="-key-features-" />

## ┌ Key Features ┐

⚙️ Zero-config, **one-minute setup** with a **single CLI command**

🔐 AWS providers for smooth **deployment** and **certificate** generation

⚡ Out-of-the-box support for **static website**

💪 Future-proof, **robust architecture**

🐳 Docker commands under the hood 

✅ Full **test coverage**

🔒 Additional **security** headers

<!-- Quick Start -->
<a name="-quick-start-" />


## ┌ Quick Start ┐

By using this project, you can save time and effort in setting up your AWS static website. Its comprehensive Terraform code and thoughtful configuration options allow you to create a reliable, scalable, and performant static website on AWS without any problems.

Feel free to explore the project on [GitHub](https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3). Happy coding!

<strong>1st step</strong>:

Download two files `main.tf` and `provider.tf` from one of examples directories.

<strong>2nd step</strong>:

Run one of the following commands inside directory with those two files. <br />
( it will use docker image with HashiCorp with TerraForm application inside)

If you have used AWS CLI already, you can attach keys by running this command:

```
docker container run -it --rm -v ${PWD}:/tf -v ~/.aws:/root/.aws --workdir /tf hashicorp/terraform:latest init
```

If you haven't used AWS CLI, you can pass those keys directly, by running this command:
( don't forget to replace XXXX with your AWS keys )
```
docker container run -it --rm -e TF_VAR_aws_access_key_id=XXXXXXXX -e TF_VAR_aws_secret_access_key=XXXXXXX -v {PWD}:/tf --workdir /tf hashicorp/terraform:latest init
```

<strong>3rd step</strong>:

Run the command, that you used previously, but instead of `init` at the end of the command, write `apply`

It should look like this :
```
docker container run -it --rm -v {PWD}:/tf -v ~/.aws:/root/.aws --workdir /tf hashicorp/terraform:latest apply
```

<strong>4th step</strong>:

Upload your site into the bucket and invalidate the CloudFront cache:

```
aws s3 sync ./dist s3://$(terraform output -json bucket_names | jq -r .main) --delete
aws cloudfront create-invalidation --distribution-id <id from cloudfront_ids> --paths '/*'
```

<strong>5th step</strong>:

Profit ! 💪

<br/>

<!-- Module Examples -->
<a name="-module-examples-" />

## ┌ Module Examples ┐

All examples need the two AWS providers from [`examples/*/provider.tf`](examples/multi-site/provider.tf):
`aws.main` (your region) and `aws.acm_provider` (`us-east-1`, where CloudFront certificates live).

<details>
  <summary>Example 1 -> CloudFront + S3</summary>
    <p>

```hcl
module "website-static-cloudfront-s3" {
  source  = "nulllogic/website-static-cloudfront-s3/aws"
  version = "~> 1.0"

  sites = {
    main = {}
  }

  providers = {
    aws.main         = aws.main
    aws.acm_provider = aws.acm_provider
  }
}
```
   </p>
  <br />
  <img alt="Example 1" src="https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/raw/master/.imgs/example1.png" />
</details>

<details>
<summary>Example 2 -> CloudFront + S3 + Domain</summary>
  <p>

```hcl
module "website-static-cloudfront-s3" {
  source  = "nulllogic/website-static-cloudfront-s3/aws"
  version = "~> 1.0"

  zone_name = "example.com"

  sites = {
    main = {
      domain       = "example.com"
      www_redirect = true
    }
  }

  providers = {
    aws.main         = aws.main
    aws.acm_provider = aws.acm_provider
  }
}
```
  </p>
  <br />
  <img alt="Example 2" src="https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/raw/master/.imgs/example2.png" />
</details>

<details open>
<summary>Example 3 -> Several sites / sub-domains</summary>
  <p>

Each site gets its own bucket, distribution, cache TTLs and security headers.
All of them share one certificate (`example.com` + `*.example.com`).

```hcl
module "website-static-cloudfront-s3" {
  source  = "nulllogic/website-static-cloudfront-s3/aws"
  version = "~> 1.0"

  zone_name = "example.com"

  sites = {
    main = {
      domain       = "example.com"
      www_redirect = true
      s3           = { bucket = "example.com" }
      headers      = { content_security_policy = "default-src 'self'; img-src * data:" }
    }

    docs = {
      domain  = "docs.example.com"
      s3      = { bucket = "docs.example.com" }
      headers = { content_security_policy = "default-src 'self'; script-src 'self' 'unsafe-inline'" }
    }
  }

  providers = {
    aws.main         = aws.main
    aws.acm_provider = aws.acm_provider
  }
}

output "cloudfront_ids" {
  value = module.website-static-cloudfront-s3.cloudfront_ids # { main = "E...", docs = "E..." }
}
```

A shared CDN is just another site: turn off the index rewrite, cache for a year and
allow the other sites through CORS. See [`examples/multi-site`](examples/multi-site/main.tf).

```hcl
    cdn = {
      domain = "cdn.example.com"
      cors   = { allow_module_sites = true }
      cloudfront = {
        index_rewrite          = false
        cache                  = { min_ttl = 0, default_ttl = 31536000, max_ttl = 31536000 }
        assets_cache           = { path_patterns = [] }
        custom_error_responses = []
      }
    }
```
  </p>
</details>

## ┌ Caching rules ┐

Each site can list path rules, matched top to bottom (first match wins), and pick a
policy for everything else. Policies are **shared** across sites and created only when
used, because AWS allows 20 custom cache policies per account by default.

```hcl
  sites = {
    main = {
      domain = "example.com"
      cloudfront = {
        default_cache_policy = "html"                       # pages: 1 day, invalidate on deploy
        cache_rules = [
          { path_pattern = "/_astro/*", cache_policy = "astro-assets" },   # 1 year
        ]
        assets_cache = { path_patterns = [] }               # 1.0 rule, replaced by cache_rules
      }
    }
    docs = {
      domain = "docs.example.com"
      cloudfront = {
        default_cache_policy = "html"
        cache_rules = [
          { path_pattern = "/_astro/*",        cache_policy = "astro-assets" },
          { path_pattern = "/guide/_astro/*",  cache_policy = "astro-assets" }, # Astro app with base "/guide"
          { path_pattern = "/api/*",           cache_policy = "Managed-CachingDisabled" },
        ]
        assets_cache = { path_patterns = [] }
      }
    }
  }

  # Optional: your own policies (or override the built-in ones)
  cache_policies = {
    images = { min_ttl = 0, default_ttl = 604800, max_ttl = 2592000 }
  }
```

| Policy name          | TTLs (min / default / max)   | For                                         |
|----------------------|------------------------------|---------------------------------------------|
| `astro-assets`       | 0 / 1 year / 1 year          | hashed build files                          |
| `html`               | 1 day / 1 day / 1 day        | pages; invalidate `/*` after each deploy    |
| `Managed-*`          | AWS defined                  | AWS managed policies (don't use quota)      |
| your `cache_policies` | as configured               |                                             |

CloudFront TTLs only decide how long **edges** keep a file. Browsers follow the
`Cache-Control` header set when you upload, e.g. `public, max-age=0, must-revalidate`
for pages and `public, max-age=31536000, immutable` for `/_astro/*`.

## ┌ Inputs ┐

| Name              | Description                                                                                    | Default            |
|-------------------|------------------------------------------------------------------------------------------------|--------------------|
| `zone_name`       | Route53 public zone holding every site domain. `null` = serve from `*.cloudfront.net` only.    | `null`             |
| `certificate_arn` | Existing ACM certificate (us-east-1). `null` = issue `<zone>` + `*.<zone>` (+ deeper hosts).   | `null`             |
| `sites`           | Map of sites, see below.                                                                       | `{ main = {} }`    |
| `tags`            | Tags for every resource (merged with per-site `tags`).                                         | `{}`               |
| `cache_policies`  | Extra shared cache policies, see [Caching rules](#-caching-rules-).                           | `{}`               |

Per-site settings (all optional):

| Setting                                   | Default                                       |
|-------------------------------------------|-----------------------------------------------|
| `domain`                                  | `null`                                        |
| `www_redirect`                            | `false`                                       |
| `aliases`                                 | `[]`                                          |
| `txt_records`                             | `[]`                                          |
| `s3.bucket` / `force_destroy` / `index_html` | `s3-bucket-<uuid>` / `false` / `false`     |
| `cloudfront.default_root_object`          | `"index.html"`                                |
| `cloudfront.price_class`                  | `"PriceClass_200"`                            |
| `cloudfront.origin_shield`                | `{ enabled = false, region = "eu-west-1" }`   |
| `cloudfront.index_rewrite`                | `true` (`/about` → `/about/index.html`)       |
| `cloudfront.default_cache_policy`         | `null` (per-site policy from `cache`)         |
| `cloudfront.cache_rules`                  | `[]`                                          |
| `cloudfront.cache`                        | `min 3600 / default 3600 / max 86400`         |
| `cloudfront.assets_cache`                 | `["/_astro/*"]`, same TTLs                    |
| `cloudfront.custom_error_responses`       | 403/404 → `/404.html` (404)                   |
| `headers.content_security_policy`         | strict `default-src 'none'` policy            |
| `headers.frame_option` / `referrer_policy` / `permissions_policy` | `DENY` / `strict-origin-when-cross-origin` / `geolocation=()` |
| `headers.hsts`                            | 2 years, subdomains, preload                  |
| `headers.custom`                          | `{}`                                          |
| `cors`                                    | `null`; `{ allow_module_sites = true }` allows every site hostname |
| `cors.allowed_origins` / `allowed_methods` | `[]` / `["GET", "HEAD"]` (no preflight)     |

See [`variables.tf`](variables.tf) for the full list.

## ┌ Outputs ┐

| Name              | Description                                                                 |
|-------------------|-----------------------------------------------------------------------------|
| `sites`           | Per-site map: domain, url, bucket, CloudFront id/arn/domain, OAC id, ...    |
| `cloudfront_ids`  | `{ <site> = <distribution id> }`, e.g. for cache invalidation               |
| `bucket_names`    | `{ <site> = <bucket name> }`, e.g. for `aws s3 sync`                        |
| `certificate_arn` | ACM certificate in use                                                      |
| `zone_id`         | Route53 zone id                                                             |

## ┌ Upgrading from 0.x ┐

See [UPGRADING.md](UPGRADING.md). Name your existing site `main` and the upgrade is in place.

## ┌ Contributing ┐

See [Contributing](https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/tree/master/CONTRIBUTING.md)

## ┌ Changelog ┐

See [Changelog](https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/tree/master/CHANGELOG.md)

## ┌ License ┐

Licensed under the MIT [License](https://github.com/nulllogic/terraform-aws-website-static-cloudfront-s3/tree/master/LICENSE.md)
