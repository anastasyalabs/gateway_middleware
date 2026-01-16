require "rails_helper"

RSpec.describe "Gateway -> Middleware init", type: :request do
  before do
    # Makes request.base_url = http://our-app.test in controller
    host! "our-app.test"
  end
def gateway_headers(body_json)
  ts = Time.now.to_i.to_s
  secret = Rails.application.config.x.gateway_hmac_secret
  data = "#{ts}.#{body_json}"
  sig = OpenSSL::HMAC.hexdigest("SHA256", secret, data)

  {
    "X-Timestamp" => ts,
    "X-Signature" => sig,
    "Content-Type" => "application/json"
  }
end

it "forwards payload to provider init and returns redirect_url" do
  payload = { amount: 1000, currency: "EUR", id: "unique_id" }
  body_json = payload.to_json

  stub = stub_request(:post, "https://provider.example.com/transactions/init")
    .with(headers: { "Content-Type" => "application/json" }, body: body_json)
    .to_return(status: 200, body: { transaction_id: "123", status: "pending" }.to_json)

  post "/gateway/transactions",
       params: payload,
       as: :json,
       headers: gateway_headers(body_json)

  expect(response).to have_http_status(:ok)
  redirect = JSON.parse(response.body)["redirect_url"]

  expect(redirect).to include("/transactions/auth/123")
  expect(redirect).to include("token=")

  expect(stub).to have_been_requested
end
it "returns 401 without signature" do
  post "/gateway/transactions",
       params: { amount: 1000, currency: "EUR", id: "unique_id" },
       as: :json

  expect(response).to have_http_status(:unauthorized)
  expect(JSON.parse(response.body)).to include("error")
end


 it "returns 502 when provider init fails" do
  payload = { amount: 1000, currency: "EUR", id: "unique_id" }
  body_json = payload.to_json

  stub_request(:post, "https://provider.example.com/transactions/init")
    .to_return(status: 500, body: "error")

  post "/gateway/transactions",
       params: payload,
       as: :json,
       headers: gateway_headers(body_json)

  expect(response).to have_http_status(:bad_gateway)
  expect(JSON.parse(response.body)).to include("error")
end

end
