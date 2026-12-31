FROM ruby:4.0.10@sha256:cac7ef0b451e3e19621bc7991f8dd0dd045f4ee57fe208ffbd2e23a9cfc38d49

RUN apt-get update \
    && apt-get install --yes --no-install-recommends jq zip \
    && rm -rf /var/lib/apt/lists/*

# Use the repository's Bundler configuration in place of the image's.
ENV BUNDLE_APP_CONFIG=/workspace/docs/.bundle

WORKDIR /workspace
