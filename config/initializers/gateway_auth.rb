# Configuration for verifying Gateway request signatures.
# The Gateway and this app must share the same HMAC secret.
Rails.application.config.x.gateway_hmac_secret =
  ENV.fetch("GATEWAY_HMAC_SECRET", "test-secret-change-me")

Rails.application.config.x.gateway_hmac_ttl_seconds =
  ENV.fetch("GATEWAY_HMAC_TTL_SECONDS", "300").to_i
