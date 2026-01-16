module Gateway
  class TransactionsController < ApplicationController
    # Enforces HMAC signature + timestamp freshness for this endpoint
    include GatewaySignatureAuth
    # This endpoint is called by another system (Gateway),
    # so we use null_session to avoid Rails CSRF raising an exception.
    protect_from_forgery with: :null_session

    def create
      # Allow only the fields we expect from the Gateway.
      # Everything else is ignored.
      payload = params.permit(:amount, :currency, :id).to_h
      # Call Provider "init" endpoint and get back transaction data.
      provider_data = ProviderClient.new.init_transaction(payload)
      
      transaction_id = provider_data["transaction_id"]
      # If Provider didn't return an id, we cannot build redirect_url.
      return render json: { error: "provider_missing_transaction_id" }, status: :bad_gateway if transaction_id.blank?
      # Generate a signed token so users cannot just guess /auth/123
      # and authorize transactions without a valid redirect.
      token = TransactionToken.generate(transaction_id)

      # Build the redirect URL in OUR system that Gateway will send the user to.
      # token is added as a query param.
      redirect_url = transaction_auth_url(
        transaction_id,
        host: Rails.application.config.x.public_host,
        protocol: Rails.application.config.x.public_scheme,
        token: token
      )

      render json: { redirect_url: redirect_url }, status: :ok
    rescue ProviderError
      # Provider init failed (network error / non-2xx)
      render json: { error: "provider_init_failed" }, status: :bad_gateway
    end
  end
end
