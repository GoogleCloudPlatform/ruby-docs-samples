# Copyright 2020 Google, LLC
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

ENV["APP_ENV"] = "test"

require_relative "../app"
require "rspec"
require "rack/test"

describe "run_events_pubsub_handler" do
  include Rack::Test::Methods

  def app
    Sinatra::Application
  end

  it "accepts POST with empty message" do
    message_json = JSON.generate({ message: { data: "" } })
    post "/", message_json, { "ce-id" => "1234" }

    expect(last_response.status).to eq 200
    expect(last_response.content_type).to start_with "text/plain"
    expect(last_response.body).to eq "Hello World! ID: 1234"
  end

  it "accepts POST with message" do
    message_enc = Base64.encode64 "Daniel"
    message_json = JSON.generate({ message: { data: message_enc } })
    post "/", message_json, { "ce-id" => "5678" }

    expect(last_response.status).to eq 200
    expect(last_response.content_type).to start_with "text/plain"
    expect(last_response.body).to eq "Hello Daniel! ID: 5678"
  end

  it "accepts POST with HTTP_CE_ID header" do
    message_enc = Base64.encode64 "Daniel"
    message_json = JSON.generate({ message: { data: message_enc } })
    post "/", message_json, { "HTTP_CE_ID" => "9012" }

    expect(last_response.status).to eq 200
    expect(last_response.content_type).to start_with "text/plain"
    expect(last_response.body).to eq "Hello Daniel! ID: 9012"
  end

  it "accepts POST without a ce-id header" do
    message_enc = Base64.encode64 "Daniel"
    message_json = JSON.generate({ message: { data: message_enc } })
    post "/", message_json, {}

    expect(last_response.status).to eq 200
    expect(last_response.content_type).to start_with "text/plain"
    expect(last_response.body).to eq "Hello Daniel! ID: "
  end

  it "treats non-string ce-id header as empty" do
    message_enc = Base64.encode64 "Daniel"
    message_json = JSON.generate({ message: { data: message_enc } })
    post "/", message_json, { "ce-id" => 1234 }

    expect(last_response.status).to eq 200
    expect(last_response.content_type).to start_with "text/plain"
    expect(last_response.body).to eq "Hello Daniel! ID: "
  end

  it "returns HTML payloads as text/plain" do
    payload = "<script>alert(1)</script>"
    message_enc = Base64.encode64 payload
    message_json = JSON.generate({ message: { data: message_enc } })
    post "/", message_json, { "ce-id" => "xss-1" }

    expect(last_response.status).to eq 200
    expect(last_response.content_type).to start_with "text/plain"
    expect(last_response.body).to eq "Hello #{payload}! ID: xss-1"
  end

  it "handles UTF-8 payloads and non-ASCII ce-id headers without encoding errors" do
    message_enc = Base64.strict_encode64 "café"
    message_json = JSON.generate({ message: { data: message_enc } })
    post "/", message_json, { "ce-id" => "id-\u2603" }

    expect(last_response.status).to eq 200
    expect(last_response.content_type).to start_with "text/plain"
    expect(last_response.body.dup.force_encoding("UTF-8")).to eq "Hello café! ID: id-\u2603"
  end

  it "scrubs invalid binary bytes in payload and frozen ASCII-8BIT ce-id headers" do
    message_enc = Base64.strict_encode64 "\xFF\xFE".b
    message_json = JSON.generate({ message: { data: message_enc } })
    raw_id = "id-\xC3".b.freeze
    post "/", message_json, { "ce-id" => raw_id }

    expect(last_response.status).to eq 200
    expect(last_response.content_type).to start_with "text/plain"
    body = last_response.body.dup.force_encoding "UTF-8"
    expect(body).to be_valid_encoding
    expect(body).to include "\uFFFD"
  end

  it "returns 400 text/plain for malformed JSON" do
    post "/", "{not-json", {}

    expect(last_response.status).to eq 400
    expect(last_response.content_type).to start_with "text/plain"
    expect(last_response.body).to eq "Invalid JSON payload"
  end

  it "returns 400 text/plain for non-object JSON payload" do
    post "/", JSON.generate(["not", "an", "object"]), {}

    expect(last_response.status).to eq 400
    expect(last_response.content_type).to start_with "text/plain"
    expect(last_response.body).to include "expected JSON object"
  end

  it "returns 400 text/plain when message is missing or not an object" do
    [
      {},
      { message: nil },
      { message: "not-an-object" }
    ].each do |payload|
      post "/", JSON.generate(payload), {}

      expect(last_response.status).to eq 400
      expect(last_response.content_type).to start_with "text/plain"
      expect(last_response.body).to include "missing message object"
    end
  end

  it "returns 400 text/plain when message data is missing or not a string" do
    [
      { message: {} },
      { message: { data: nil } },
      { message: { data: 123 } }
    ].each do |payload|
      post "/", JSON.generate(payload), {}

      expect(last_response.status).to eq 400
      expect(last_response.content_type).to start_with "text/plain"
      expect(last_response.body).to include "missing message data string"
    end
  end
end
