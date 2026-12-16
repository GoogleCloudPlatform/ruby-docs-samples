# Eventarc – Pub/Sub receiver

Receive Pub/Sub message events from Eventarc on Cloud Run, decode the base64 message payload, log the greeting to stdout, and return a `text/plain` response.

[![Run in Google Cloud][run_img]][run_link]

[run_img]: https://storage.googleapis.com/cloudrun/button.svg
[run_link]: https://console.cloud.google.com/cloudshell/editor?shellonly=true&cloudshell_image=gcr.io/cloudrun/button&cloudshell_git_repo=https://github.com/GoogleCloudPlatform/ruby-docs-samples&cloudshell_working_dir=eventarc/pubsub

## Prerequisites

- Google Cloud project with Artifact Registry, Cloud Build, Cloud Run, Eventarc, and Pub/Sub APIs enabled.
- Artifact Registry Docker repository in your target region.
- Service account granted the `roles/run.invoker` role.

## Build and deploy

Set the target project, region, Artifact Registry repository, service account, and Pub/Sub topic:

```sh
export PROJECT_ID="example-project-id"
export REGION="us-central1"
export REPOSITORY="example-repo"
export SERVICE_NAME="eventarc-pubsub"
export TOPIC_ID="example-topic"
export TRIGGER_SA="eventarc-trigger@${PROJECT_ID}.iam.gserviceaccount.com"
```

Create a Pub/Sub topic:

```sh
gcloud pubsub topics create "${TOPIC_ID}"
```

Build the container image and push it to Artifact Registry:

```sh
gcloud builds submit \
  --tag "${REGION}-docker.pkg.dev/${PROJECT_ID}/${REPOSITORY}/${SERVICE_NAME}:v1"
```

Deploy the service to Cloud Run with authenticated access required:

```sh
gcloud run deploy "${SERVICE_NAME}" \
  --image "${REGION}-docker.pkg.dev/${PROJECT_ID}/${REPOSITORY}/${SERVICE_NAME}:v1" \
  --region "${REGION}" \
  --no-allow-unauthenticated
```

Create an Eventarc trigger that forwards messages from the topic to the Cloud Run service:

```sh
gcloud eventarc triggers create "${SERVICE_NAME}-trigger" \
  --location "${REGION}" \
  --destination-run-service "${SERVICE_NAME}" \
  --destination-run-region "${REGION}" \
  --event-filters="type=google.cloud.pubsub.topic.v1.messagePublished" \
  --transport-topic="projects/${PROJECT_ID}/topics/${TOPIC_ID}" \
  --service-account="${TRIGGER_SA}"
```

## Verify

Publish a message to the topic:

```sh
gcloud pubsub topics publish "${TOPIC_ID}" --message="Hello there"
```

Read the logged greeting from Cloud Logging:

```sh
gcloud logging read 'textPayload: "Hello there!"' --limit=5
```

## Unit tests

Install dependencies and run the RSpec suite:

```sh
bundle install
bundle exec rspec
```
