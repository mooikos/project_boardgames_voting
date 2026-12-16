# syntax=docker/dockerfile:1

# Base Ruby runtime matching .tool-versions
ARG RUBY_VERSION=3.4.13
FROM ruby:${RUBY_VERSION}-slim AS base

WORKDIR /app

# Production runtime environment defaults
ENV RACK_ENV="production" \
    APP_ENV="production" \
    BUNDLE_DEPLOYMENT="1" \
    BUNDLE_WITHOUT="development:test" \
    BUNDLE_PATH="/usr/local/bundle"

# Build stage: install native extension toolchains and bundle production gems
FROM base AS build

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential libpq-dev pkg-config && \
    rm -rf /var/lib/apt/lists/*

COPY Gemfile Gemfile.lock ./
RUN gem install bundler -v 4.0.3 --no-document && \
    bundle install --jobs 4 --retry 3 && \
    rm -rf "${BUNDLE_PATH}"/ruby/*/cache "${BUNDLE_PATH}"/ruby/*/bundler/gems/*/.git

# Final runtime image: minimal OS libraries + non-root user
FROM base

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y libpq5 && \
    rm -rf /var/lib/apt/lists/* && \
    groupadd --system --gid 1000 app && \
    useradd --uid 1000 --gid 1000 --create-home --shell /bin/bash app

COPY --from=build /usr/local/bundle /usr/local/bundle
COPY --chown=app:app . .

USER app

EXPOSE 8080

CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
