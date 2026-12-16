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

$stdout.sync = true

# [START cloud_tasks_appengine_quickstart]
require "sinatra"
# [END cloud_tasks_appengine_quickstart]

# Allows all hosts in development
configure :development do
  set :host_authorization, { permitted_hosts: [] }
end

# [START cloud_tasks_appengine_quickstart]
get "/" do
  # Basic index to verify app is serving
  "Hello World!"
end

post "/log_payload" do
  content_type "text/plain"

  # App Engine strips external X-AppEngine-* headers and Cloud Tasks sets
  # X-AppEngine-QueueName on delivery. This check applies only to App Engine
  # targets; generic HTTP targets require OIDC token verification.
  queue_name = request.env["HTTP_X_APPENGINE_QUEUENAME"].to_s.strip
  halt 403, "Forbidden" if queue_name.empty?

  request.body.rewind if request.body.respond_to? :rewind
  data = request.body.read
  sanitized = data.tr "\r\n", " "
  puts "Received task with payload: #{sanitized}"
  "Printed task payload"
end
# [END cloud_tasks_appengine_quickstart]
