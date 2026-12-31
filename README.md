# geblang-auth

Authentication for [Geblang](https://github.com/dwgebler/geblang): sign-in with Google, Microsoft, Apple, GitLab, GitHub or any
OpenID Connect provider, passkeys, access tokens for APIs, and one-time codes. It works with any web framework, or none.

## Install

Needs Geblang 1.55.1 or later.

```sh
geblang install https://github.com/dwgebler/geblang-auth
```

## A first look

```gb
import gebauth.oauth2 as oauth2;
import gebauth.providers as providers;
import secrets;

# Once, at startup.
let google = providers.google({
    "clientId": secrets.requireEnv("GOOGLE_CLIENT_ID"),
    "clientSecret": secrets.requireEnv("GOOGLE_CLIENT_SECRET"),
    "redirectUri": "https://example.com/auth/google/callback",
});

# When the user clicks "Sign in": store the flow, then redirect to start.url.
let start = google.begin();
session["login"] = start.flow.toDict();

# In the callback, with `query` as a dict of the query parameters.
let saved = session["login"] as dict<string, any>;
session.remove("login");
let login = google.finish(oauth2.Flow(saved), query);
# The user is login.issuer and login.subject, together.
```

The package never stores anything itself: you keep the short-lived `flow` in the user's session, and the users in your database.

## Try it

Two complete sites, each in one file:

- [examples/passkeys.gb](examples/passkeys.gb) creates accounts and signs in with passkeys. It needs no setup:

  ```sh
  git clone https://github.com/dwgebler/geblang-auth && cd geblang-auth
  GEBLANG_PATH=src geblang examples/passkeys.gb
  ```

- [examples/sign_in.gb](examples/sign_in.gb) signs in with GitHub or any OpenID Connect provider.

## Guides

| Guide | Module |
|---|---|
| [Sign in with a provider](docs/01-sign-in.md) | `gebauth.oidc`, `gebauth.providers` |
| [Passkeys](docs/02-passkeys.md) | `gebauth.webauthn` |
| [OAuth2: call another service's API](docs/03-oauth2.md) | `gebauth.oauth2` |
| [Protect your own API](docs/04-protect-an-api.md), including MCP servers | `gebauth.bearer` |
| [Authenticator apps and recovery codes](docs/05-one-time-codes.md) | `gebauth.otp`, `gebauth.recovery` |
| [Errors](docs/06-errors.md) | `gebauth.errors` |
| [Testing and the network](docs/07-testing.md) | `gebauth.transport` |
| [Security checklist](docs/08-security.md) | |

`geblang doc src` prints every class and function. `gebauth.support` and `gebauth.jwt` are internal and not meant for
apps. Our other packages use them, so they stay compatible throughout 1.x.

## What has been tested

The tests run on both Geblang backends. Every sign-in and token flow also runs against a real Keycloak server, passkeys are
checked with the W3C's official test vectors, and the passkey example has been used in Chromium with a simulated device.

Google, Microsoft, Apple, GitLab and GitHub follow their published documentation, but have not been tried with real accounts
yet, and neither have physical security keys. Please [open an issue](https://github.com/dwgebler/geblang-auth/issues) if one
misbehaves.

## Development

`make` checks the code and runs the tests. `make interop` starts Keycloak in Docker and runs every flow against it. The
[changelog](CHANGELOG.md) lists what changed.

## Licence

MIT, see [LICENSE](LICENSE). The tests use data from W3C, see [THIRD-PARTY.md](THIRD-PARTY.md).
