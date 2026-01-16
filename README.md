# README

# Gateway / Provider Middleware (Ruby on Rails)

This project is a small **Ruby on Rails middleware application** that sits between a **Gateway** system and a **Provider** system.

The Gateway never talks to the Provider directly. Instead, it communicates with this middleware, which:

- verifies that Gateway requests are authentic
- forwards requests to the Provider
- builds redirect URLs inside this app
- handles user redirection and final authorization

The application is fully covered by request specs, and **all Provider HTTP calls are stubbed** (no real external calls).

---

## Architecture overview

The diagram above shows the full request flow between the User, Gateway, Middleware (this app) and Provider.

Key points illustrated:

The Gateway never talks to the Provider directly

All Gateway requests are signed with HMAC and verified by the middleware

The middleware builds its own redirect_url

A signed, time-limited token protects the authorization URL

## Sequence diagram

![Sequence diagram](docs/images/sequence_diagram.png)

---

## Flow description

### 1. Gateway → Middleware (init transaction)

**Endpoint**

```

POST /gateway/transactions

```

**Request (example)**

```json
{
  "amount": 1000,
  "currency": "EUR",
  "id": "unique_id"
}
```

**What happens**

1. The request is authenticated using an HMAC signature (`X-Timestamp`, `X-Signature`).
2. The payload is forwarded to the Provider `POST /transactions/init` endpoint.
3. The Provider responds with a `transaction_id`.
4. The middleware generates a signed, time-limited token.
5. The middleware builds a redirect URL inside this app.

**Response (example)**

```json
{
  "redirect_url": "https://our-app.test/transactions/auth/123?token=..."
}
```

---

### 2. User → Middleware → Provider (authorize transaction)

**Endpoint**

```
GET /transactions/auth/:id
```

**What happens**

1. The middleware verifies the signed token from the query parameters.
2. If the token is invalid or expired, the request fails immediately.
3. If valid, the middleware calls the Provider:

   ```
   PUT /transactions/auth/:id
   ```

4. Based on the Provider response:

   - `success` → render `"success"`
   - anything else → render `"failed"`

---

## Security features

- **HMAC request signing** for Gateway → Middleware communication
- **Timestamp freshness check** to prevent replay attacks
- **Constant-time signature comparison**
- **Signed, time-limited tokens** for `/transactions/auth/:id` URLs
- **Early failure** when tokens are missing or invalid (Provider is not called)

---

## Configuration

### Environment variables

| Variable                   | Description                                     | Default                        |
| -------------------------- | ----------------------------------------------- | ------------------------------ |
| `GATEWAY_HMAC_SECRET`      | Shared secret used to verify Gateway signatures | `test-secret-change-me`        |
| `GATEWAY_HMAC_TTL_SECONDS` | Allowed timestamp drift (seconds)               | `300`                          |
| `PROVIDER_BASE_URL`        | Base URL of the Provider API                    | `https://provider.example.com` |
| `PUBLIC_HOST`              | Public hostname used in redirect URLs           | `our-app.test`                 |
| `PUBLIC_SCHEME`            | Scheme used in redirect URLs                    | `https`                        |
| `AUTH_TOKEN_TTL_SECONDS`   | Lifetime of auth tokens (seconds)               | `600`                          |

> ⚠️ In production, all secrets **must** be provided via environment variables.

---

## Testing

### Running the test suite

```
bundle exec rspec
```

### Testing strategy

- **Request specs** cover the full HTTP flow
- **WebMock** stubs all Provider HTTP requests
- **No real external network calls** are allowed

Example cases covered:

- Valid Gateway request returns redirect URL
- Missing or invalid signature → `401 Unauthorized`
- Provider init failure → `502 Bad Gateway`
- Successful authorization → `success`
- Failed authorization → `failed`
- Missing token does not call Provider

---

## Project structure

```
app/
  controllers/
    concerns/
      gateway_signature_auth.rb
    gateway/
      transactions_controller.rb
    transactions_controller.rb
  services/
    provider_client.rb
    transaction_token.rb
config/
  initializers/
    gateway_auth.rb
    public_host.rb
spec/
  requests/
    gateway_transaction_spec.rb
    transactions_auth_spec.rb
```

---

## Notes

- This project is intentionally minimal and focused on middleware behavior.
- No database is required.
- Responses are plain text (`success` / `failed`) as required by the task.

---

## Author

Anastasija Ancigina
