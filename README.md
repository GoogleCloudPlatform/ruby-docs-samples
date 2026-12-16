# Ruby docs samples

[![CI Ruby](https://github.com/GoogleCloudPlatform/ruby-docs-samples/actions/workflows/ci-ruby.yml/badge.svg)](https://github.com/GoogleCloudPlatform/ruby-docs-samples/actions/workflows/ci-ruby.yml)

This repository holds Ruby samples for Google Cloud documentation on
[cloud.google.com](https://cloud.google.com). It focuses on runtime
environments (App Engine, Cloud Functions, and Cloud Run) and multi-product
tutorials.

Other Google Cloud Ruby samples live in the client library repositories:

* [google-cloud-ruby](https://github.com/googleapis/google-cloud-ruby) holds
  samples for individual API client libraries inside each gem's `samples` or
  `snippets` directory.
* [google-auth-library-ruby](https://github.com/googleapis/google-auth-library-ruby/tree/main/samples)
  holds authentication samples.

Browse samples across repositories at
[Google Cloud Samples](https://cloud.google.com/docs/samples?l=ruby).

## Run a sample locally

1. Clone the repository:

   ```bash
   git clone https://github.com/GoogleCloudPlatform/ruby-docs-samples.git
   cd ruby-docs-samples
   ```

2. Open a sample directory and check its `README.md` for prerequisites and
   environment variables. For example, the Cloud CDN sample runs without Google
   Cloud credentials:

   ```bash
   cd cdn
   bundle install
   bundle exec rspec
   ```

   Most samples use RSpec (`bundle exec rspec`). Some use Minitest (such as
   `bundle exec rake test` in `functions/`) or a `bin/run_tests` script.

## Lint

From the repository root, install the shared development dependencies and run
RuboCop:

```bash
bundle install
bundle exec rubocop
```

## Continuous integration

Pull requests targeting `main` and pushes to `main` run the
[CI Ruby](.github/workflows/ci-ruby.yml) GitHub Actions workflow on Ruby 3.3
and Ruby 4.0. The workflow runs RuboCop across the repository, checks Ruby and
YAML syntax, and executes the allowlisted unit tests that run without Google
Cloud credentials.

Existing Kokoro presubmit checks remain active for samples that require live
Google Cloud projects.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request.
Contributors must follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## License

Apache 2.0. See [LICENSE](LICENSE).
