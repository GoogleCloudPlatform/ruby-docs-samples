# Copyright 2018 Google, Inc
# Licensed under the Apache License, Version 2.0 (the "License")
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http:#www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# [START cloud_tasks_appengine_create_task]
require "google/cloud/tasks"

# Create an App Engine Task
#
# @param [String] project_id Google Cloud project ID (for example, "example-project-id").
# @param [String] location_id App Engine location ID (for example, "us-central1").
# @param [String] queue_id Cloud Tasks queue ID (for example, "example-appengine-queue").
# @param [String] payload Request body for the task.
# @param [Integer] seconds Delay, in seconds, before processing the task.
def create_task project_id, location_id, queue_id, payload: nil, seconds: nil
  # Instantiates a client.
  client = Google::Cloud::Tasks.cloud_tasks

  # Construct the fully qualified queue name.
  parent = client.queue_path project: project_id, location: location_id, queue: queue_id

  # Construct task.
  task = {
    app_engine_http_request: {
      http_method:  "POST",
      relative_uri: "/log_payload"
    }
  }

  # Add payload to task body.
  if payload
    task[:app_engine_http_request][:body] = payload
  end

  # Add scheduled time to task.
  if seconds
    timestamp = Google::Protobuf::Timestamp.new
    timestamp.seconds = Time.now.to_i + seconds.to_i
    task[:schedule_time] = timestamp
  end

  # Send create task request.
  puts "Sending task #{task}"
  response = client.create_task parent: parent, task: task

  puts "Created task #{response.name}" if response.name
end
# [END cloud_tasks_appengine_create_task]

if $PROGRAM_NAME == __FILE__
  project_id  = ARGV.shift
  location_id = ARGV.shift
  queue_id    = ARGV.shift
  payload     = ARGV.shift
  seconds     = ARGV.shift

  if project_id && queue_id && location_id
    create_task(
      project_id,
      location_id,
      queue_id,
      payload: payload,
      seconds: seconds
    )
  else
    puts <<~USAGE
      Usage: ruby create_task.rb <GOOGLE_CLOUD_PROJECT> <LOCATION_ID> <QUEUE_ID> [payload] [seconds]

      Arguments:
        GOOGLE_CLOUD_PROJECT  Google Cloud project ID (for example, example-project-id)
        LOCATION_ID           App Engine location ID (for example, us-central1)
        QUEUE_ID              Cloud Tasks queue ID (for example, example-appengine-queue)

      Authentication:
        Uses Application Default Credentials (ADC). Run
        `gcloud auth application-default login` for local development.

    USAGE
  end
end
