require "date"

class SimplicateProjectProcessor
  REGISTRATION_FIELD = "urenregistratie"

  def self.interesting?(project)
    Array(project["custom_fields"]).any? do |field|
      next false unless field["name"].to_s.casecmp?(REGISTRATION_FIELD)

      yes = Array(field["options"]).find { |option| option["label"].to_s.casecmp?("Ja") }
      yes && field["value"].to_s == yes["value"].to_s
    end
  end

  def self.call(projects)
    Array(projects).select { |project| interesting?(project) }.map { |project| normalize(project) }
  end

  def self.normalize(project)
    raise SimplicateApiClient::RequestError, "Simplicate gaf een ongeldig project terug." unless project.is_a?(Hash)
    id, name = project.values_at("id", "name")
    raise SimplicateApiClient::RequestError, "Simplicate-project mist id of name." if id.blank? || name.blank?

    budget = project.dig("budget", "hours", "amount_budget") || project["budget_hours_amount_budget"]
    recorded = project.dig("budget", "hours", "amount_spent") || project["budget_hours_amount_spent"]
    status = project["project_status"]
    {
      "id" => id.to_s, "name" => name.to_s,
      "status" => normalize_status(status.is_a?(Hash) ? status["label"] : status),
      "budget" => numeric(budget), "recorded" => numeric(recorded),
      "updatedAt" => format_date(project["updated_at"] || project["modified"] || project["created_at"]),
      "phases" => []
    }
  end

  def self.numeric(value)
    number = value.blank? ? 0 : Float(value.to_s.tr(",", "."))
    raise ArgumentError unless number.finite?
    number
  rescue ArgumentError, TypeError
    raise SimplicateApiClient::RequestError, "Simplicate gaf ongeldige uren terug."
  end
  private_class_method :numeric

  def self.normalize_status(value)
    case value.to_s.strip.downcase
    when "complete", "completed", "closed", "finished", "afgerond" then "Afgerond"
    when "hold", "on hold", "on-hold", "paused" then "On hold"
    else "Actief"
    end
  end
  private_class_method :normalize_status

  def self.format_date(value)
    Date.parse(value.to_s).strftime("%d-%m-%Y") if value.present?
  rescue Date::Error
    value.to_s
  end
  private_class_method :format_date
end
