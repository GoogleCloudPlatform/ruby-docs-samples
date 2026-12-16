# Copyright 2020 Google, LLC.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#    http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# Install production gems in a builder stage so compilers stay out of the runtime image.
FROM ruby:3.4-slim-trixie AS builder

ENV BUNDLE_PATH=/usr/local/bundle \
    BUNDLE_DEPLOYMENT=true \
    BUNDLE_WITHOUT="test"

RUN apt-get update && \
    apt-get install -y --no-install-recommends build-essential libssl-dev && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /build
COPY Gemfile Gemfile.lock ./
RUN bundle install && \
    rm -rf /usr/local/bundle/ruby/*/cache && \
    chmod -R a+rX /usr/local/bundle

# Copy installed gems and application source into a minimal non-root runtime image.
FROM ruby:3.4-slim-trixie AS runtime

ENV APP_ENV=production \
    BUNDLE_PATH=/usr/local/bundle \
    BUNDLE_DEPLOYMENT=true \
    BUNDLE_WITHOUT="test"

RUN groupadd --gid 65532 nonroot && \
    useradd --uid 65532 --gid 65532 --create-home --shell /usr/sbin/nologin nonroot

WORKDIR /app
COPY --from=builder /usr/local/bundle /usr/local/bundle
COPY . .

USER 65532:65532

CMD ["bundle", "exec", "ruby", "app.rb"]
