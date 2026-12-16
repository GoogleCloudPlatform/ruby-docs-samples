# Ruby Google Cloud Tasks sample for Google App Engine

Run a [Cloud Tasks](https://cloud.google.com/tasks) handler on the App Engine
[standard environment][appengine-standard] and enqueue tasks from the command
line.

* `app.rb`: Receives App Engine task POST requests at `/log_payload`.
* `app.yaml`: Configures the app for the App Engine Ruby standard environment.
* `create_task.rb`: Creates App Engine tasks targeting `/log_payload`.

## Contents

* [Setup](#setup)
* [Running locally](#running-locally)
* [Creating a queue](#creating-a-queue)
* [Deploying to App Engine](#deploying-to-app-engine)
* [Creating tasks](#creating-tasks)
* [Request verification](#request-verification)
* [Running the tests](#running-the-tests)

## Setup

1.  Follow the setup steps in [appengine/README.md](../README.md).
1.  Enable the Cloud Tasks API in the
    [Google Cloud console](https://console.cloud.google.com/apis/library/cloudtasks.googleapis.com).
1.  Configure [Application Default Credentials (ADC)](https://cloud.google.com/docs/authentication/provide-credentials-adc).
    For local development, run:

    ```bash
    gcloud auth application-default login
    ```

    In Google Cloud, attach a service account with the Cloud Tasks Enqueuer
    role (`roles/cloudtasks.enqueuer`).
1.  Install dependencies (requires Ruby 3.3 or later):

    ```bash
    bundle install
    ```

## Running locally

Start the Sinatra server on port 8080:

```bash
bundle exec ruby app.rb -p 8080 -o 0.0.0.0
```

Send a local test request with the `X-AppEngine-QueueName` header set:

```bash
curl -X POST http://localhost:8080/log_payload \
  -H "X-AppEngine-QueueName: example-appengine-queue" \
  -d "hello"
```

## Creating a queue

Create a Cloud Tasks queue in the same region as your App Engine application:

```bash
gcloud tasks queues create example-appengine-queue --location=us-central1
```

New queues route App Engine tasks to the default App Engine service and version
unless configured otherwise.

## Deploying to App Engine

Deploy the handler to the App Engine standard environment:

```bash
gcloud app deploy app.yaml
```

Verify the index page responds:

```bash
gcloud app browse
```

## Creating tasks

Export your project, location, and queue identifiers:

```bash
export GOOGLE_CLOUD_PROJECT=example-project-id
export LOCATION_ID=us-central1
export QUEUE_ID=example-appengine-queue
```

Enqueue a task targeting `/log_payload` with a payload:

```bash
bundle exec ruby create_task.rb "$GOOGLE_CLOUD_PROJECT" "$LOCATION_ID" "$QUEUE_ID" "hello"
```

Schedule a task to run 30 seconds later by passing the optional delay argument:

```bash
bundle exec ruby create_task.rb "$GOOGLE_CLOUD_PROJECT" "$LOCATION_ID" "$QUEUE_ID" "hello" 30
```

Read the logged payload from App Engine:

```bash
gcloud app logs read
```

## Request verification

The `/log_payload` handler rejects requests without a non-blank
`X-AppEngine-QueueName` header with HTTP `403`, replaces carriage returns and
newlines before logging the payload, and returns a plain-text acknowledgment
(`Printed task payload`) without echoing the request body.

App Engine strips external `X-AppEngine-*` headers and Cloud Tasks sets
`X-AppEngine-QueueName` on delivery (logged-in application administrators can
still set these headers for testing). This trust model applies only to App
Engine targets; for generic HTTP targets, verify OIDC tokens instead.

## Running the tests

Run the handler unit tests without Google Cloud credentials:

```bash
bundle exec rspec --tag ~integration
```

Run the full suite (including the live task-creation test, which requires ADC
and a queue named `my-appengine-queue`):

```bash
bundle exec rspec
```

[appengine-standard]: https://cloud.google.com/appengine/docs/standard/ruby
