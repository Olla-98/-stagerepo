require "test_helper"

class ProjectsControllerTest < ActionDispatch::IntegrationTest
  test "reports when the Simplicate connection is not configured" do
    user = users(:one)

    user.project_assignments.create!(
      simplicate_project_id: "project-1"
    )

    names = %w[
      SIMPLICATE_SUBDOMAIN
      SIMPLICATE_API_KEY
      SIMPLICATE_API_SECRET
    ]

    original_values = names.to_h do |name|
      [name, ENV[name]]
    end

    names.each { |name| ENV.delete(name) }

    begin
      get "/projects",
        headers: {
          "Authorization" => "Bearer #{user.api_token}"
        }
    ensure
      original_values.each do |name, value|
        if value.nil?
          ENV.delete(name)
        else
          ENV[name] = value
        end
      end
    end

    assert_response :service_unavailable

    assert_equal(
      "De Simplicate-koppeling is nog niet volledig ingesteld.",
      response.parsed_body["error"]
    )
  end

  test "does not return projects without authentication" do
    get "/projects"

    assert_response :unauthorized
  end

  test "returns only projects assigned to the authenticated user" do
    first_user = users(:one)
    second_user = users(:two)

    first_user.project_assignments.create!(
      simplicate_project_id: "project-1"
    )

    second_user.project_assignments.create!(
      simplicate_project_id: "project-2"
    )

    projects = [
      { "id" => "project-1", "name" => "First project" },
      { "id" => "project-2", "name" => "Second project" }
    ]

    requested_ids = []

    service = Object.new

    service.define_singleton_method(:projects_for) do |ids:|
      normalized_ids = Array(ids).map(&:to_s)
      requested_ids << normalized_ids

      projects.select do |project|
        normalized_ids.include?(project.fetch("id"))
      end
    end

    original_new = SimplicateService.method(:new)

    SimplicateService.define_singleton_method(:new) do
      service
    end

    begin
      get "/projects",
        headers: {
          "Authorization" => "Bearer #{first_user.api_token}"
        }

      assert_response :ok

      assert_equal(
        ["project-1"],
        response.parsed_body.map { |project| project["id"] }
      )

      get "/projects",
        headers: {
          "Authorization" => "Bearer #{second_user.api_token}"
        }

      assert_response :ok

      assert_equal(
        ["project-2"],
        response.parsed_body.map { |project| project["id"] }
      )
    ensure
      SimplicateService.define_singleton_method(:new, original_new)
    end

    assert_equal(
      [["project-1"], ["project-2"]],
      requested_ids
    )
  end
end
