require "rails_helper"

RSpec.describe "Transaction auth", type: :request do
  let(:transaction_id) { "123" }
  let(:provider_url) { "https://provider.example.com/transactions/auth/123" }
  let(:token) { TransactionToken.generate(transaction_id) }

  it "renders success when provider says success" do
    stub_request(:put, provider_url).to_return(
      status: 200,
      body: { status: "success" }.to_json,
      headers: { "Content-Type" => "application/json" }
    )

    get "/transactions/auth/123", params: { token: token }

    expect(response).to have_http_status(:ok)
    expect(response.body).to eq("success")
    expect(WebMock).to have_requested(:put, provider_url).once
  end

  it "renders failed when provider returns non-2xx" do
    stub_request(:put, provider_url).to_return(
      status: 500,
      body: { status: "failed" }.to_json,
      headers: { "Content-Type" => "application/json" }
    )

    get "/transactions/auth/123", params: { token: token }

    expect(response).to have_http_status(:ok)
    expect(response.body).to eq("failed")
    expect(WebMock).to have_requested(:put, provider_url).once
  end

  it "renders failed when provider returns 200 but status failed" do
    stub_request(:put, provider_url).to_return(
      status: 200,
      body: { status: "failed" }.to_json,
      headers: { "Content-Type" => "application/json" }
    )

    get "/transactions/auth/123", params: { token: token }

    expect(response).to have_http_status(:ok)
    expect(response.body).to eq("failed")
    expect(WebMock).to have_requested(:put, provider_url).once
  end

  it "renders failed when token is missing and does not call provider" do
    get "/transactions/auth/123"

    expect(response).to have_http_status(:ok)
    expect(response.body).to eq("failed")
    expect(WebMock).not_to have_requested(:put, provider_url)
  end
end
