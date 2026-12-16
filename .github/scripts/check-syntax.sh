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

# Checks syntax for all Ruby files (including spec/ and test/ directories
# excluded from RuboCop) and validates YAML syntax for GitHub workflow configs
# and App Engine app.yaml files.
#
# Run from the repository root:
#   .github/scripts/check-syntax.sh

set -euo pipefail

ruby -ryaml - <<'RUBY'
$VERBOSE = nil

skip_dirs = %w[.git .bundle vendor]
skip_pattern = %r{(?:\A|/)(?:#{skip_dirs.map { |d| Regexp.escape(d) }.join("|")})/}

errors = 0

rb_files = Dir.glob("**/*.rb", File::FNM_DOTMATCH)
              .reject { |path| path.match?(skip_pattern) || File.directory?(path) }
              .sort

rb_files.each do |path|
  RubyVM::InstructionSequence.compile_file(path)
rescue SyntaxError, EncodingError => e
  message = e.message.lines.first&.strip || e.class.name
  puts "::error file=#{path}::#{message}"
  errors += 1
end

puts "Checked #{rb_files.size} Ruby files."

# Rails config/database*.yml files contain ERB tags and are not plain YAML, so
# scope YAML checks to GitHub config and App Engine app.yaml files.
yaml_files = (
  Dir.glob(".github/**/*.{yml,yaml}", File::FNM_DOTMATCH) +
  Dir.glob("**/app.yaml", File::FNM_DOTMATCH)
).reject { |path| path.match?(skip_pattern) || File.directory?(path) }
 .uniq
 .sort

yaml_files.each do |path|
  YAML.safe_load_file(path, aliases: true)
rescue Psych::Exception => e
  message = e.message.lines.first&.strip || e.class.name
  puts "::error file=#{path}::#{message}"
  errors += 1
end

puts "Checked #{yaml_files.size} YAML files."

if errors > 0
  puts "::error::Syntax validation failed with #{errors} error(s)."
  exit 1
end
RUBY
