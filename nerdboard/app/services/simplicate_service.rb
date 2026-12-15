
require "date"
require "json"
require "faraday"

class SimplicateService
  class ConfigurationError < StandardError; end
  class RequestError < StandardError; end

  PAGE_SIZE = 100

  def initialize(connection: nil)
    @subdomain = ENV["SIMPLICATE_SUBDOMAIN"]
    @api_key = ENV["SIMPLICATE_API_KEY"]
    @api_secret = ENV["SIMPLICATE_API_SECRET"]

    validate_configuration!

    @connection = connection || Faraday.new(
      url: "https://#{@subdomain}.simplicate.nl"
    )

    @connection.headers["Authentication-Key"] = @api_key
    @connection.headers["Authentication-Secret"] = @api_secret
    @connection.headers["Accept"] = "application/json"
    @connection.headers["Content-Type"] = "application/json"

    @connection.options.open_timeout = 5
    @connection.options.timeout = 15
  end

  def all_projects
    fetch_all("/projects/project").map do |project|
      normalize_project(project)
    end
  end

  def projects_for(ids:)
    project_ids = Array(ids).map(&:to_s).reject(&:blank?).uniq

    return [] if project_ids.empty?

    filters = {
      "q[id][in]" => project_ids.join(",")
    }

    fetch_all("/projects/project", filters).map do |project|
      normalize_project(project)
    end
  end

  def organizations
    fetch_all("/crm/organization").map do |organization|
      id = organization["id"]

      if id.blank?
        raise RequestError,
              "Simplicate-organisatie mist het verplichte veld id."
      end

      {
        "id" => id.to_s,
        "name" => organization["name"].presence || "Naam niet beschikbaar"
      }
    end
  end

  private

  def validate_configuration!
    unless @subdomain&.match?(/\A[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\z/i)
      raise ConfigurationError,
            "SIMPLICATE_SUBDOMAIN moet het account-subdomein bevatten."
    end

    if @api_key.blank? || @api_secret.blank?
      raise ConfigurationError,
            "SIMPLICATE_API_KEY en SIMPLICATE_API_SECRET moeten zijn ingesteld."
    end
  end

  def fetch_all(path, filters = {})
    records = []
    offset = 0

    loop do
      query = filters.merge(
        "limit" => PAGE_SIZE.to_s,
        "offset" => offset.to_s,
        "metadata" => "count,limit,offset"
      )

      response = request(path, query)
      page = response["data"]

      unless page.is_a?(Array)
        raise RequestError,
              "Simplicate gaf geen geldige projectlijst terug."
      end

      records.concat(page)
      offset += page.length

      metadata = response["metadata"]
      total = metadata.is_a?(Hash) ? metadata["count"] : nil

      break if page.empty?
      break if page.length < PAGE_SIZE
      break if total && offset >= total.to_i
    end

    records
  end

  def request(path, query)
    response = @connection.get("/api/v2#{path}", query)

    unless response.success?
      raise RequestError,
            "Simplicate gaf HTTP-status #{response.status} terug."
    end

    parsed_response = JSON.parse(response.body.to_s)

    unless parsed_response.is_a?(Hash)
      raise RequestError,
            "Simplicate gaf een ongeldig API-antwoord terug."
    end

    parsed_response
  rescue JSON::ParserError, TypeError
    raise RequestError,
          "Simplicate gaf een ongeldig JSON-antwoord terug."
  rescue Faraday::Error => error
    raise RequestError,
          "Simplicate is niet bereikbaar (#{error.class})."
  end

  def normalize_project(project)
    unless project.is_a?(Hash)
      raise RequestError,
            "Simplicate gaf een ongeldig project terug."
    end

    id = project["id"]
    name = project["name"]

    if id.blank?
      raise RequestError,
            "Simplicate-project mist het verplichte veld id."
    end

    if name.blank?
      raise RequestError,
            "Simplicate-project mist het verplichte veld name."
    end

    status = project["project_status"]
    status_label = status.is_a?(Hash) ? status["label"] : status

    budget = project["budget_hours_amount_budget"] ||
             project.dig("budget", "hours", "amount", "budget")

    recorded = project["budget_hours_amount_spent"] ||
               project.dig("budget", "hours", "amount", "spent")

    {
      "id" => id.to_s,
      "name" => name.to_s,
      "status" => normalize_status(status_label),
      "budget" => numeric_value(budget),
      "recorded" => numeric_value(recorded),
      "updatedAt" => format_date(
        project["updated_at"] || project["modified"] || project["created_at"]
      ),
      "phases" => []
    }
  end

  def numeric_value(value)
    return 0 if value.blank?

    number = Float(value)

    unless number.finite?
      raise RequestError,
            "Simplicate gaf een ongeldig urenbudget terug."
    end

    number
  rescue ArgumentError, TypeError
    raise RequestError,
          "Simplicate gaf een ongeldig urenbudget terug."
  end

  def normalize_status(value)
    case value.to_s.strip.downcase
    when "complete", "completed", "closed", "finished", "afgerond"
      "Afgerond"
    when "hold", "on hold", "on-hold", "paused"
      "On hold"
    else
      "Actief"
    end
  end

  def format_date(value)
    return "" if value.blank?

    Date.parse(value.to_s).strftime("%d-%m-%Y")
  rescue Date::Error
    value.to_s
  end
end
