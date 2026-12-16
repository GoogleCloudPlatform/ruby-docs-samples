#!/usr/bin/env bash
# Copyright 2026 Google LLC
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# Runs the allowlisted test files named in CREDENTIAL_FREE_TESTS.
#
# Run from the repository root:
#   CREDENTIAL_FREE_TESTS="cdn/spec/sign_url_spec.rb" \
#     .github/scripts/test-samples.sh

set -euo pipefail

IFS=$' \t\n' read -r -d '' -a tests < <(printf '%s\0' "${CREDENTIAL_FREE_TESTS:-}") || true
if [ "${#tests[@]}" -eq 0 ]; then
  echo "::error::CREDENTIAL_FREE_TESTS is empty."
  exit 1
fi

echo "Running ${#tests[@]} allowlisted credential-free test file(s)."

if [ -n "${RUNNER_TEMP:-}" ]; then
  work_dir="${RUNNER_TEMP}/ruby-samples-ci"
  rm -rf "$work_dir"
  mkdir -p "$work_dir"
else
  work_dir="$(mktemp -d)"
  trap 'rm -rf "$work_dir"' EXIT
fi

find_sample_dir() {
  local dir
  dir="$(dirname "$1")"
  while [ "$dir" != "." ] && [ "$dir" != "/" ]; do
    if [ -f "$dir/Gemfile" ]; then
      printf '%s\n' "$dir"
      return 0
    fi
    dir="$(dirname "$dir")"
  done
  return 1
}

ran=0
failed=0

for test_file in "${tests[@]}"; do
  if [ ! -f "$test_file" ]; then
    echo "::error::$test_file is listed in CREDENTIAL_FREE_TESTS but does not exist."
    failed=1
    continue
  fi

  if ! sample_dir="$(find_sample_dir "$test_file")"; then
    echo "::error::No sample Gemfile found above $test_file."
    failed=1
    continue
  fi

  rel_test="${test_file#"${sample_dir}/"}"
  bundle_slug="${sample_dir//\//__}"
  bundle_dir="${work_dir}/${bundle_slug}"

  echo "::group::${test_file}"

  if [ ! -f "${bundle_dir}/.install_ok" ] && [ ! -f "${bundle_dir}/.install_failed" ]; then
    mkdir -p "$bundle_dir"
    # Resolve from a temporary copy of Gemfile without Gemfile.lock so stale
    # lockfiles (for example, older Bundler pins or missing default gems such as
    # base64) neither fail the install nor dirty the checkout. Assumes standalone
    # Gemfiles with no relative gemspec, path:, or eval_gemfile directives.
    cp "${sample_dir}/Gemfile" "${bundle_dir}/Gemfile"
    if ! BUNDLE_GEMFILE="${bundle_dir}/Gemfile" \
         BUNDLE_PATH="${bundle_dir}/vendor" \
         BUNDLE_IGNORE_CONFIG=1 \
         bundle install --quiet; then
      echo "::error::bundle install failed for ${sample_dir}."
      touch "${bundle_dir}/.install_failed"
      failed=1
      echo "::endgroup::"
      continue
    fi
    touch "${bundle_dir}/.install_ok"
  elif [ -f "${bundle_dir}/.install_failed" ]; then
    echo "::error::Skipping ${test_file} because bundle install failed for ${sample_dir}."
    failed=1
    echo "::endgroup::"
    continue
  fi

  case "$rel_test" in
    *_spec.rb)
      if ! (
        cd "$sample_dir" &&
        BUNDLE_GEMFILE="${bundle_dir}/Gemfile" \
        BUNDLE_PATH="${bundle_dir}/vendor" \
        BUNDLE_IGNORE_CONFIG=1 \
        bundle exec rspec --format documentation "$rel_test"
      ); then
        failed=1
      fi
      ;;
    *_test.rb)
      if ! (
        cd "$sample_dir" &&
        BUNDLE_GEMFILE="${bundle_dir}/Gemfile" \
        BUNDLE_PATH="${bundle_dir}/vendor" \
        BUNDLE_IGNORE_CONFIG=1 \
        bundle exec ruby -Itest "$rel_test"
      ); then
        failed=1
      fi
      ;;
    *)
      echo "::error::Unsupported test file suffix: ${test_file}"
      failed=1
      echo "::endgroup::"
      continue
      ;;
  esac

  echo "::endgroup::"
  ran=$((ran + 1))
done

echo "Test files run: ${ran}"
if [ "$ran" -eq 0 ] && [ "$failed" -eq 0 ]; then
  echo "::error::No test files ran."
  exit 1
fi
exit "$failed"
