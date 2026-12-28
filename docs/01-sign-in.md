# Sign in with a provider

This guide lets people sign in to your site with Google, Microsoft, Apple, GitLab, GitHub or any other OpenID Connect
provider. [examples/sign_in.gb](../examples/sign_in.gb) is a complete site you can run.

## How it works

1. Your site calls `begin()`, stores the `flow` it returns, and sends the browser to its `url`.
2. The user signs in at the provider, which sends them back to your callback address.
3. Your site takes the stored flow and calls `finish()`, which returns a `Login`.

`finish` checks everything the standards require: that the callback belongs to this browser and this provider, that the ID
token is genuine, unexpired and meant for you, and that the code was not intercepted (PKCE).

## Create a client

Register your site with the provider first. You give it your callback address and get a client ID and a secret.

```gb
import gebauth.providers as providers;
import secrets;

let google = providers.google({
    "clientId": secrets.requireEnv("GOOGLE_CLIENT_ID"),
    "clientSecret": secrets.requireEnv("GOOGLE_CLIENT_SECRET"),
    "redirectUri": "https://example.com/auth/google/callback",
});
```

This fetches the provider's configuration, so do it once, at startup or on first use, and share the client between requests.
It holds nothing about any user.

Give each provider its own callback address. Addresses must use `https`, except on `localhost`.

| Provider | Create it with | Notes |
|---|---|---|
| Google | `providers.google(options)` | |
| Microsoft | `providers.microsoft(tenant, options)` | See [Microsoft](#microsoft) |
| Apple | `providers.apple(options)` | See [Apple](#apple) |
| GitLab | `providers.gitlab(options)` | `baseUrl` for your own server |
| GitHub | `providers.github(options)` | See [GitHub](#github) |
| Any other | `oidc.discover(issuer, options)` | From `gebauth.oidc` |

## Start and finish

```gb
import gebauth.errors as errors;
import gebauth.oauth2 as oauth2;

# When the user clicks "Sign in":
let start = google.begin();
session["login"] = start.flow.toDict();
# Now redirect the browser to start.url.

# In the callback, where `query` is a dict of the query parameters:
let saved = session["login"] as dict<string, any>;
session.remove("login");
try {
    let login = google.finish(oauth2.Flow(saved), query);
    # Find your user by login.issuer and login.subject, and start a session.
} catch (errors.AuthError e) {
    # Show "The sign-in did not work. Try again." and log e.code.
}
```

- **Keep the flow on the server,** tied to the browser by a cookie. It holds secrets, so do not put it in the URL.
- **Delete the flow before calling `finish`,** so that it works only once. It expires after 10 minutes.
- **Change the session id** when the user is signed in.

`begin` takes options: `scopes`, `redirectUri`, `maxAge` (how many seconds ago the user may have signed in at the provider),
`resource` (see [OAuth2](03-oauth2.md#name-the-api)) and `params`, for extra settings such as `{"prompt": "select_account"}`.

## Find the right account

| Field | Use |
|---|---|
| `login.issuer`, `login.subject` | Together, the user's permanent identity. Use both as the key |
| `login.verifiedEmail()` | The address, or null unless the provider vouches for it |
| `login.claims` | Everything in the ID token, such as `name` and `picture` |
| `login.tokens` | The access token and, if you asked for one, the refresh token |

**Do not link accounts because the email addresses match.** Someone could have created an account at your site with an address
they do not own, and would then share it with the real owner. Ask the user to sign in to the existing account first, then link
the provider from there.

## Provider notes

### Microsoft

`tenant` decides who can sign in:

| Tenant | Who |
|---|---|
| Your directory's ID | Your organisation only |
| `"organizations"` | Any work or school account |
| `"consumers"` | Personal accounts |
| `"common"` | Both of those |

With `"organizations"` or `"common"`, any organisation in the world can sign in unless you list the ones you accept in
`allowedTenants`, by directory ID.

### Apple

Apple uses a key in place of a secret:

```gb
let apple = providers.apple({
    "clientId": "com.example.web",
    "teamId": "ABCDE12345",
    "keyId": "XYZ9876543",
    "privateKey": secrets.requireEnv("APPLE_PRIVATE_KEY"),    # the text of the .p8 file
    "redirectUri": "https://example.com/auth/apple/callback",
});
```

- Apple returns with a form `POST` from its own site. Pass the form's fields to `finish`, and set the cookie that finds the
  flow with `SameSite=None; Secure`, or the browser will not send it.
- The user's name comes only once, the first time they sign in, and is not signed. Read it with
  `providers.appleName(form)`.

### GitHub

GitHub does not support OpenID Connect, so `finish` reads the profile from GitHub's API and returns the same kind of `Login`.
The subject is the user's numeric ID, which stays the same if they rename themselves. The email is their primary address, if
verified.

## Read more of the profile

If the ID token lacks what you need, ask the provider. This is for OpenID Connect providers, not GitHub:

```gb
let profile = google.userinfo(login.tokens.accessToken, login.subject);
```

## Sign out

Ending your own session is enough for most sites. To end the session at the provider too, where it supports that, redirect to:

```gb
let address = client.logoutUrl({
    "idToken": idToken,
    "returnTo": "https://example.com/goodbye",
});
```

Some providers can also tell you when a user signs out there. Give the provider an address on your site, and check what it
posts:

```gb
let notice = client.verifyLogoutToken(form["logout_token"] as string);
# End this user's sessions: notice.issuer with notice.subject, or notice.sessionId.
```

One of `subject` and `sessionId` can be null. Remember `notice.tokenId` until `notice.expiresAt`, and ignore repeats.

## Options

These work for `oidc.discover` and every ready-made provider:

| Option | Meaning |
|---|---|
| `clientId`, `clientSecret`, `redirectUri` | From registering with the provider |
| `scopes` | Default `openid`, `profile` and `email` |
| `authMethod` | How the secret is sent: `basic`, `post`, `private_key_jwt` or `none`. Usually found for you |
| `params` | Extra settings for every sign-in |
| `leewaySeconds` | Clock difference allowed when checking tokens. Default 60 |
| `flowTtlSeconds` | How long a sign-in may take. Default 600 |
| `allowHs256` | Accept ID tokens signed with the client secret. Off by default |
| `transport`, `clock` | See [Testing](07-testing.md) |

If your customers can choose the issuer, pass `transport.HttpTransport({"blockPrivateNetworks": true})`, so that nobody can
point your server at your own network.
