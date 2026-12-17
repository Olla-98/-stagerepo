require "json"
require "faraday"

class SimplicateApiClient
  class ConfigurationError < StandardError; end
  class RequestError < StandardError; end

  PAGE_SIZE = 100

  def initialize(connection: nil)
    subdomain = ENV["SIMPLICATE_SUBDOMAIN"]
    api_key = ENV["SIMPLICATE_API_KEY"]
    api_secret = ENV["SIMPLICATE_API_SECRET"]
    unless subdomain&.match?(/\A[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\z/i) && api_key.present? && api_secret.present?
      raise ConfigurationError, "Simplicate API-configuratie ontbreekt of is ongeldig."
    end

    @connection = connection || Faraday.new(url: "https://#{subdomain}.simplicate.nl")
    @connection.headers["Authentication-Key"] = api_key
    @connection.headers["Authentication-Secret"] = api_secret
    @connection.headers["Accept"] = "application/json"
    @connection.headers["Content-Type"] = "application/json"
    @connection.options.open_timeout = 5
    @connection.options.timeout = 15
  end

  def projects(organization_id:)
    if organization_id.blank?
      raise RequestError, "De Simplicate-organisatie van deze klant ontbreekt."
    end

    registration_field = fetch_all("/projects/projectcustomfields").find do |field|
      field["name"].to_s.casecmp?(SimplicateProjectProcessor::REGISTRATION_FIELD)
    end
    yes_option = Array(registration_field&.dig("options")).find do |option|
      option["label"].to_s.casecmp?("Ja")
    end

    unless yes_option && yes_option["value"].present?
      raise RequestError, "Simplicate-projectveld 'urenregistratie' met optie 'Ja' is niet gevonden."
    end

    fetch_all(
      "/projects/project",
      "q[custom_fields.#{SimplicateProjectProcessor::REGISTRATION_FIELD}]" => yes_option["value"],
      "q[organization.id]" => organization_id
    )
  end

  def customer_contact_for_email(email)
    contacts = fetch_all(
      "/crm/contactperson",
      "q[person.email]" => email,
      "q[or][work_email]" => email
    )
    contacts.find do |contact|
      person = contact["person"].is_a?(Hash) ? contact["person"] : {}
      [person["email"], person["work_email"], contact["work_email"], contact["email"]]
        .compact.any? { |candidate| candidate.to_s.casecmp?(email.to_s) }
    end
  end

  private

  def fetch_all(path, filters = {})
    records = []
    offset = 0
    loop do
      response = @connection.get("/api/v2#{path}", filters.merge(
        "limit" => PAGE_SIZE.to_s, "offset" => offset.to_s
      ))
      raise RequestError, "Simplicate gaf HTTP-status #{response.status} terug." unless response.success?
      body = JSON.parse(response.body.to_s)
      page = body.is_a?(Hash) ? body["data"] : nil
      raise RequestError, "Simplicate gaf geen geldige lijst terug." unless page.is_a?(Array)
      records.concat(page)
      offset += page.length
      break if page.empty? || page.length < PAGE_SIZE
    end
    records
  rescue JSON::ParserError, TypeError
    raise RequestError, "Simplicate gaf een ongeldig JSON-antwoord terug."
  rescue Faraday::Error => error
    raise RequestError, "Simplicate is niet bereikbaar (#{error.class})."
  end
end
