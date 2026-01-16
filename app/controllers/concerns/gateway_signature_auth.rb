# Verifies that calls coming from the Gateway are authentic.
# The idea: the Gateway signs the request body using a shared secret,
# and we verify that signature before allowing the request to proceed.
module GatewaySignatureAuth
  extend ActiveSupport::Concern

  included do
     # Run signature verification before every controller action
    # in controllers that include this concern.
    before_action :verify_gateway_signature!
  end

  private

  def verify_gateway_signature!
    # Timestamp and HMAC signature are expected in headers.
    ts = request.headers["X-Timestamp"].to_s
    sig = request.headers["X-Signature"].to_s

    # Reject immediately if either header is missing.
    return render_unauthorized("missing_signature") if ts.blank? || sig.blank?
    # Prevent replay attacks by requiring a "fresh" timestamp.
    return render_unauthorized("invalid_timestamp") unless fresh_timestamp?(ts)

    # IMPORTANT: we sign the *raw request body* exactly as received.
    # Using raw_post avoids re-encoding JSON differently (which would break the signature).
    raw_body = request.raw_post.to_s
    # Gateway and us must agree on the exact format: "#{timestamp}.#{raw_body}"
    expected = compute_hmac("#{ts}.#{raw_body}")
    
    # Use constant-time compare to avoid timing attacks.
    unless secure_compare_hex(expected, sig)
      return render_unauthorized("invalid_signature")
    end
  end

  def fresh_timestamp?(ts)
    # Convert to integer; if it isn't an integer, rescue and return false.
    t = Integer(ts)
    now = Time.now.to_i

    # Accept timestamps that are within TTL seconds (configurable).
    # This is what prevents captured requests from being replayed later.
    (now - t).abs <= Rails.application.config.x.gateway_hmac_ttl_seconds
  rescue ArgumentError
    false
  end

  def compute_hmac(data)
    # Shared secret between Gateway and our middleware.
    secret = Rails.application.config.x.gateway_hmac_secret
    OpenSSL::HMAC.hexdigest("SHA256", secret, data)
  end

  # Constant-time comparison.
  # Expects two hex strings of equal length.
  def secure_compare_hex(a, b)
    return false if a.blank? || b.blank?
    ActiveSupport::SecurityUtils.secure_compare(a, b)
  rescue StandardError
    false
  end

  def render_unauthorized(code)
    render json: { error: code }, status: :unauthorized
  end
end
