class TransactionsController < ApplicationController
  # GET /transactions/auth/:id
  # This is the URL that the user visits after the Gateway redirects them.
  def auth
    transaction_id = params[:id].to_s
    token = params[:token].to_s
    # Token contains signed transaction_id + issued-at time.
    verified_id = TransactionToken.verify(token)
    # If token is invalid/expired or doesn't match the URL id,
    # we treat it as a failed authorization attempt.
    unless verified_id == transaction_id
      return render plain: "failed", status: :ok
    end
    # Now we call Provider to actually authorize the transaction.
    result = ProviderClient.new.auth_transaction(transaction_id)
    # ProviderClient returns:
    #   { status_code: Integer, body: Hash }
    status = result[:body]["status"]
    # Success requires:
    #   - HTTP status 2xx AND
    #   - JSON status exactly "success"
    ok = result[:status_code].between?(200, 299) && status == "success"

    render plain: (ok ? "success" : "failed"), status: :ok
  rescue StandardError
    # Any unexpected error is handled as "failed" (safe default).
    render plain: "failed", status: :ok
  end
end
