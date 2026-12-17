class ProjectsController < ApplicationController
  before_action :authenticate_request

  def index
    projects = SimplicateService.new.projects(
      organization_id: current_user.simplicate_organization_id
    )
    render json: projects, status: :ok
  rescue SimplicateService::ConfigurationError => error
    Rails.logger.error("Simplicate configuration error: #{error.message}")
    render json: { error_code: "simplicate_not_configured" }, status: :service_unavailable
  rescue SimplicateService::RequestError => error
    Rails.logger.error("Simplicate request error: #{error.message}")
    render json: { error_code: "projects_unavailable" }, status: :bad_gateway
  end
end
