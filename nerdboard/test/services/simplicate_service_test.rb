
require "test_helper"
require "uri"

class SimplicateServiceTest < ActiveSupport::TestCase
  Response = Struct.new(:status, :body) do
    def success?
      status >= 200 && status < 300
    end
  end

  Request = Struct.new(:uri, :headers)

  FakeOptions = Struct.new(:open_timeout, :timeout)

  class FakeConnection
    attr_reader :headers, :options

    def initialize(host:, response:)
      @host = host
      @response = response
      @headers = {}
      @options = FakeOptions.new
      @last_request = nil
    end

    def get(path, query = {})
      uri = URI::HTTPS.build(
        host: @host,
        path: path,
        query: URI.encode_www_form(query)
      )

      @last_request = Request.new(uri, @headers.dup)

      @response
    end

    def last_request
      @last_request
    end
  end

  test "requests and normalizes projects across organizations visible to the API user" do
    response = Response.new(
      200,
      {
        data: [
          {
            id: "project-1",
            name: "Website",
            organization: { id: "org-42" },
            project_status: { label: "Active" },
            budget_hours_amount_budget: "80",
            budget_hours_amount_spent: "24.5",
            updated_at: "2026-10-12T10:00:00Z",
            note: "Website updates"
          },
          {
            id: "project-2",
            name: "Other",
            organization_id: "org-99"
          }
        ],
        metadata: { count: 2 }
      }.to_json
    )

    connection = FakeConnection.new(
      host: "nerds.simplicate.nl",
      response: response
    )

    with_configuration do
      projects = SimplicateService.new(
        connection: connection
      ).projects_for(ids: ["project-1", "project-2"])

      assert_equal(
        ["project-1", "project-2"],
        projects.map { |project| project.fetch("id") }
      )

      assert_equal(
        {
          "id" => "project-1",
          "name" => "Website",
          "status" => "Actief",
          "budget" => 80.0,
          "recorded" => 24.5,
          "updatedAt" => "12-10-2026",
          "phases" => []
        },
        projects.first
      )

      request = connection.last_request

      assert_equal "private-key", request.headers["Authentication-Key"]
      assert_equal "private-secret", request.headers["Authentication-Secret"]
      assert_equal "application/json", request.headers["Content-Type"]

      query = URI.decode_www_form(request.uri.query).to_h

      assert_equal "project-1,project-2", query["q[id][in]"]
      assert_nil query["q[organization.id]"]
    end
  end

  test "raises a clear error when the API rejects the credentials" do
    response = Response.new(401, "{}")

    connection = FakeConnection.new(
      host: "nerds.simplicate.nl",
      response: response
    )

    with_configuration do
      error = assert_raises(SimplicateService::RequestError) do
        SimplicateService.new(
          connection: connection
        ).projects_for(ids: ["project-1"])
      end

      assert_equal(
        "Simplicate gaf HTTP-status 401 terug.",
        error.message
      )
    end
  end

  test "lists organizations with their Simplicate IDs" do
    response = Response.new(
      200,
      {
        data: [
          { id: "org-42", name: "Klant BV" },
          { id: "org-43", name: nil }
        ],
        metadata: { count: 2 }
      }.to_json
    )

    connection = FakeConnection.new(
      host: "nerds.simplicate.nl",
      response: response
    )

    with_configuration do
      organizations = SimplicateService.new(
        connection: connection
      ).organizations

      assert_equal(
        [
          { "id" => "org-42", "name" => "Klant BV" },
          { "id" => "org-43", "name" => "Naam niet beschikbaar" }
        ],
        organizations
      )

      assert_equal "nerds.simplicate.nl", connection.last_request.uri.host
      assert_equal "/api/v2/crm/organization", connection.last_request.uri.path
    end
  end

  private

  def with_configuration
    keys = %w[
      SIMPLICATE_SUBDOMAIN
      SIMPLICATE_API_KEY
      SIMPLICATE_API_SECRET
    ]

    original = keys.to_h { |key| [key, ENV[key]] }

    ENV["SIMPLICATE_SUBDOMAIN"] = "nerds"
    ENV["SIMPLICATE_API_KEY"] = "private-key"
    ENV["SIMPLICATE_API_SECRET"] = "private-secret"

    yield
  ensure
    original.each do |key, value|
      if value.nil?
        ENV.delete(key)
      else
        ENV[key] = value
      end
    end
  end
end
