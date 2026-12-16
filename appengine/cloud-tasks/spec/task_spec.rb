# Copyright 2018 Google, Inc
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

require_relative "../app"
require "rspec"
require "rack/test"

describe "CloudTasks", type: :feature do
  include Rack::Test::Methods

  def app
    Sinatra::Application
  end

  it "returns Hello World" do
    get "/"
    expect(last_response.body).to include("Hello World!")
  end

  describe "POST /log_payload" do
    let(:queue_header) { { "HTTP_X_APPENGINE_QUEUENAME" => "my-appengine-queue" } }

    it "accepts requests from Cloud Tasks without echoing the payload" do
      post "/log_payload", "<script>test</script>", queue_header
      expect(last_response.status).to eq(200)
      expect(last_response.content_type).to start_with("text/plain")
      expect(last_response.body).to eq("Printed task payload")
      expect(last_response.body).not_to include("<script>")
    end

    it "rejects requests without X-AppEngine-QueueName" do
      post "/log_payload", "Hello"
      expect(last_response.status).to eq(403)
      expect(last_response.content_type).to start_with("text/plain")
      expect(last_response.body).to eq("Forbidden")
    end

    it "rejects requests with an empty X-AppEngine-QueueName" do
      post "/log_payload", "Hello", { "HTTP_X_APPENGINE_QUEUENAME" => "" }
      expect(last_response.status).to eq(403)
      expect(last_response.content_type).to start_with("text/plain")
      expect(last_response.body).to eq("Forbidden")
    end

    it "rejects requests with a whitespace-only X-AppEngine-QueueName" do
      post "/log_payload", "Hello", { "HTTP_X_APPENGINE_QUEUENAME" => "   \t  " }
      expect(last_response.status).to eq(403)
      expect(last_response.content_type).to start_with("text/plain")
      expect(last_response.body).to eq("Forbidden")
    end

    it "replaces carriage returns and newlines before logging" do
      expect {
        post "/log_payload", "line1\r\nline2\nline3\rline4", queue_header
      }.to output("Received task with payload: line1  line2 line3 line4\n").to_stdout
      expect(last_response.status).to eq(200)
    end
  end

  context "creating a task", :integration do
    before :all do
      require "google/cloud/tasks"
      @project_id = ENV["GOOGLE_CLOUD_PROJECT"]
      location_id = ENV["LOCATION_ID"] || "us-east1"
      @queue_id   = "my-appengine-queue"

      client = Google::Cloud::Tasks.cloud_tasks
      parent = client.queue_path project: @project_id, location: location_id, queue: @queue_id

      begin
        client.get_queue name: parent
      rescue StandardError
        location_id = "us-east4"
      end
      @location_id = location_id
    end

    it "can create a task" do
      snippet_filepath = File.join __dir__, "..", "create_task.rb"
      payload = "Hello"

      output = `ruby #{snippet_filepath} #{@project_id} #{@location_id} #{@queue_id} #{payload}`

      expect(output).to include("Created task")
    end
  end
end
