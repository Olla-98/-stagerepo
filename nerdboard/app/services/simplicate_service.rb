class SimplicateService
  ConfigurationError = SimplicateApiClient::ConfigurationError
  RequestError = SimplicateApiClient::RequestError

  def initialize(api_client: SimplicateApiClient.new)
    @api_client = api_client
  end

  def projects(organization_id:)
    SimplicateProjectProcessor.call(@api_client.projects(organization_id: organization_id))
  end

  def customer_contact_for_email(email)
    @api_client.customer_contact_for_email(email)
  end
end
