# Generates and verifies signed tokens for /transactions/auth/:id links.
# Prevents anyone from authorizing arbitrary transaction IDs by guessing URLs.
class TransactionToken
  PURPOSE = "transaction_auth".freeze

  def self.generate(transaction_id)
    # Payload is signed; users cannot change transaction_id or iat without invalidating token.
    verifier.generate(
      { transaction_id: transaction_id.to_s, iat: Time.now.to_i },
      purpose: PURPOSE
    )
  end

  # returns transaction_id string if valid, else nil
  def self.verify(token)
    payload = verifier.verify(token.to_s, purpose: PURPOSE)
    # Extra check: even if signature is valid, token must not be expired.
    return nil unless fresh?(payload)

    payload["transaction_id"].to_s
  rescue ActiveSupport::MessageVerifier::InvalidSignature, ArgumentError
    nil
  end
  # Uses app secret_key_base to sign tokens.
  def self.verifier
    secret = Rails.application.secret_key_base
    ActiveSupport::MessageVerifier.new(secret, digest: "SHA256", serializer: JSON)
  end
  private_class_method :verifier

  def self.fresh?(payload)
    ttl = ENV.fetch("AUTH_TOKEN_TTL_SECONDS", "600").to_i # 10 min default
    iat = payload["iat"].to_i
    # iat must exist and must be within TTL window.
    iat > 0 && (Time.now.to_i - iat) <= ttl
  end
  private_class_method :fresh?
end
