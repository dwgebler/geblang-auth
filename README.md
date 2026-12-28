# geblang-auth

Authentication building blocks for Geblang, with no framework dependency.

| Module | What it does |
|---|---|
| `gebauth.oidc` | OpenID Connect sign-in, logout and ID token checks |
| `gebauth.providers` | Google, Microsoft, Apple, GitLab and GitHub |
| `gebauth.oauth2` | OAuth2 client: code flow with PKCE, client credentials, device flow, refresh, revocation, introspection |
| `gebauth.bearer` | Checks access tokens sent to your API, and tells clients where to sign in |
| `gebauth.webauthn` | Passkeys and security keys |
| `gebauth.otp` | Authenticator app codes (TOTP and HOTP) |
| `gebauth.recovery` | Single-use recovery codes |

**Status:** in development, with no release yet, so anything may still change. Every OAuth2 and OpenID Connect flow is tested
against a real Keycloak, and passkeys against the W3C's test vectors and in Chromium with a virtual authenticator. Google,
Microsoft, Apple, GitLab and GitHub, and physical security keys, have not been tried for real yet.

## Install

Needs Geblang 1.55.1 or later.

```sh
geblang install https://github.com/dwgebler/geblang-auth
```

The package never stores anything. Methods that start something return a `flow`; keep it in the
user's server-side session, and **delete it before calling `finish`** so that it works only once.

## Sign in with a provider

```gb
import gebauth.oauth2 as oauth2;
import gebauth.providers as providers;

# Once, at startup: this fetches the provider's configuration.
let google = providers.google({
    "clientId": clientId,
    "clientSecret": clientSecret,
    "redirectUri": "https://example.com/auth/google/callback",
});

# When the user clicks "Sign in".
let start = google.begin();
session["login"] = start.flow.toDict();
# Redirect to start.url.

# In the callback. `query` is a dict of the query parameters.
let flow = oauth2.Flow(session["login"]);
session.remove("login");
let login = google.finish(flow, query);
```

Find the account by `login.issuer` and `login.subject` together. Do not link accounts by email address
alone. `login.verifiedEmail()` is null unless the provider vouches for the address.

Give each provider its own `redirectUri`. `finish` also refuses a flow that another provider started.

If the client signs in to the provider with a key (`privateKey`), its assertion names the issuer as
audience. A provider that insists on its token address needs `assertionAudience`.

For any other OpenID Connect provider, use `oidc.discover(issuer, options)`. Apple posts its callback
from its own site, so the cookie holding that flow needs `SameSite=None; Secure`.

## Passkeys

```gb
import gebauth.webauthn as webauthn;

let site = webauthn.RelyingParty({
    "id": "example.com",
    "name": "Example",
    "origins": ["https://example.com"],
});

# Register, for a user who is already signed in.
let start = site.beginRegistration(user.publicId, user.name, existing: user.passkeys);
# Send start.options as JSON, keep start.flow, then with the browser's answer:
let credential = site.finishRegistration(flow, answer);

# Sign in.
let start = site.beginAuthentication();
let stored = findPasskey(webauthn.credentialId(answer));
let result = site.finishAuthentication(flow, answer, stored);
```

To confirm a user who is already signed in, pass their passkeys: `beginAuthentication(user.passkeys)`. An
empty list is refused, because it would let anyone's passkey answer.

- Store credentials with a unique index on `id`, and save `result.credential` after each sign-in.
- `userHandle` is kept on the user's device: use a random id, never an email address.
- When `result.userVerified` is true, the passkey counts as two factors.
- `gebauth.webauthn.browser.SCRIPT` is the matching JavaScript, with `register` and `signIn`.

## Protect an API

```gb
import gebauth.bearer as bearer;

let verifier = bearer.JwtVerifier({
    "issuer": "https://id.example.com",
    "audience": "https://api.example.com",
    "jwksUri": "https://id.example.com/jwks",
});
let access = verifier.verify(token);
access.requireScopes(["orders:read"]);
```

A client that needs a token for one API names it with the `resource` option, such as
`"resource": "https://api.example.com"`, and it is then sent with every sign-in and token request.

### Tell clients where to sign in

An API can publish which provider issues its tokens (RFC 9728):

```gb
let api = bearer.ProtectedResource({
    "resource": "https://example.com/mcp",
    "authorizationServers": ["https://id.example.com"],
    "scopes": ["orders:read"],
});
# Serve api.metadata() as JSON at api.metadataPath, with no token needed.
# Refuse a request with 401 and this WWW-Authenticate header:
let header = api.challenge(failure, ["orders:read"]);    # null when no token was sent
```

`resource` must be exactly the address clients use, and the same as the verifier's `audience`.

### Protect an MCP server

Geblang's `mcp` module publishes the metadata and sends the header itself. Give it `api.metadata()` and check the tokens:

```gb
server.httpHandler({
    "allowedHosts": ["example.com"],
    "resourceMetadata": api.metadata(),
    "authenticate": func(string token, dict<string, any> request): any {
        try {
            return verifier.verify(token).subject;
        } catch (errors.AuthError e) {
            return null;
        }
    },
});
```

## Authenticator app codes

```gb
import gebauth.otp as otp;

string secret = otp.generateSecret();
string address = otp.totpUri(secret, "Example", "ada@example.com");    # show as a QR code
?int step = otp.verifyTotp(secret, code, now, afterStep: user.lastStep);
```

Null means the code is wrong. Otherwise save the step, so the code cannot be used again.
Save it with a condition, such as `UPDATE ... WHERE last_step < ?`, and accept the code only if a row changed. Always limit failed attempts.

## Errors

Every refusal throws `gebauth.errors.AuthError` with a stable `code`, such as `state_mismatch` or
`token_expired`. Wrong settings throw `ValueError`. Messages never contain secrets.

## Development

`make` checks the code and runs the tests on both Geblang backends. `make interop` starts Keycloak in
Docker and runs every flow against it. The WebAuthn fixtures in
`tests/fixtures` are the W3C's official test vectors.
