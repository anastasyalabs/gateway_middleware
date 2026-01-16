class ProviderClient
  def initialize(connection: nil)
    # Allow passing a pre-built connection (useful for tests or dependency injection).
    @connection = connection || Faraday.new(url: base_url) do |f|
      # Timeouts prevent hanging requests from blocking app threads
      f.options.timeout = 3
      f.options.open_timeout = 2
      f.adapter Faraday.default_adapter
    end
  end
 # Calls Provider init endpoint: POST /transactions/init
  # Returns parsed JSON Hash, or raises ProviderError if non-2xx.
  def init_transaction(payload)

    res = @connection.post("/transactions/init") do |req|
      req.headers["Content-Type"] = "application/json"
      req.body = payload.to_json
    end

    # We treat any non-2xx as a provider failure.
    raise ProviderError, "Non-2xx: #{res.status}" unless res.status.between?(200, 299)

    JSON.parse(res.body)
  end
  # Calls Provider auth endpoint: PUT /transactions/auth/:id
  # Returns a normalized result hash:
  #   { status_code: Integer, body: Hash }
  def auth_transaction(transaction_id)

    res = @connection.put("/transactions/auth/#{transaction_id}") do |req|
      req.headers["Content-Type"] = "application/json"
    end

    { status_code: res.status, body: safe_json(res.body) }
  end

  private

  def base_url
    # Configurable by env var (good for different environments).
    ENV.fetch("PROVIDER_BASE_URL", "https://provider.example.com")
  end
  # Provider might return non-JSON bodies; we treat those as empty hash.
  def safe_json(body)
    JSON.parse(body)
  rescue JSON::ParserError
    {}
  end
end

class ProviderError < StandardError; end
