# Public URL settings used when we generate redirect_url for the Gateway.
# This is the hostname/scheme that the Gateway (and the user) must be able to reach.
Rails.application.config.x.public_host = ENV.fetch("PUBLIC_HOST", "our-app.test")
Rails.application.config.x.public_scheme = ENV.fetch("PUBLIC_SCHEME", "https")
