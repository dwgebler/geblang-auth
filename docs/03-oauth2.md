# OAuth2: call another service's API

Use `gebauth.oauth2` when you want a token for an API, not to learn who the user is. For sign-in, see
[Sign in with a provider](01-sign-in.md). A client from there has this one inside it, as `client.oauth`.

## Create a client

```gb
import gebauth.oauth2 as oauth2;

let client = oauth2.Client({
    "clientId": "my-app",
    "clientSecret": clientSecret,
    "redirectUri": "https://example.com/connect/callback",
    "authorizationEndpoint": "https://id.example.net/authorize",
    "tokenEndpoint": "https://id.example.net/token",
    "issuer": "https://id.example.net",
    "scopes": ["calendar.read"],
});
```

Set `issuer` if the provider publishes one. It protects the callback when you use several providers.

## Act for a user

This works like sign-in: `begin`, store the flow, redirect, then `finish`.

```gb
let start = client.begin();
# Store start.flow.toDict(), and redirect to start.url. In the callback:
let tokens = client.finish(oauth2.Flow(saved), query);
```

The result is a `TokenSet` with `accessToken`, `refreshToken`, `expiresAt`, `scopes` and `raw`, the whole answer. `scopes` is
what the user granted, which can be less than you asked for.

## Refresh a token

```gb
if (tokens.isExpired(now)) {
    tokens = client.refresh(tokens.refreshToken as string);
    # Store tokens.refreshToken again: many providers change it each time.
}
```

Let only one request refresh at a time. Providers that change the refresh token treat a second use of the old one as theft, and
end the user's access. If `refresh` throws a `ProviderError` with the code `invalid_grant`, ask the user to connect again.

## Act for your own service

```gb
let tokens = client.clientCredentials(["reports.read"]);
```

## Sign in on a device without a browser

For a TV or a command-line tool. The client needs a `deviceAuthorizationEndpoint`.

```gb
let device = client.beginDevice();
io.println("Open ${device.verificationUri} and enter ${device.userCode}");
let tokens = client.waitForDevice(device);
```

`waitForDevice` blocks until the user approves, refuses or runs out of time. To do other work meanwhile, call
`client.pollDevice(device)` every `device.intervalSeconds`. It returns null until the user has approved.

## Name the API

A provider that serves several APIs needs to know which one a token is for. MCP servers always need this.

```gb
let tokens = client.clientCredentials(["orders.read"], resource: "https://api.example.com");
```

Set `resource` in the client's options to send it every time, or pass it to `begin`, `refresh` or `beginDevice`.

## Revoke or look up a token

```gb
client.revoke(tokens.refreshToken as string, "refresh_token");
let details = client.introspect(accessToken);    # null when the token is no longer active
```

These need a `revocationEndpoint` and an `introspectionEndpoint`.

## How the client proves who it is

| `authMethod` | Needs |
|---|---|
| `basic` | `clientSecret`, sent in a header. The default when there is a secret |
| `post` | `clientSecret`, sent in the form |
| `private_key_jwt` | `privateKey` as PEM, and usually `keyId` and `signingAlg` (default RS256) |
| `none` | Nothing, for apps that cannot keep a secret |

`clientSecret` can also be a function that returns the current secret.

With `private_key_jwt`, the assertion is addressed to the issuer. For a provider that insists on its token address, set
`assertionAudience`.

PKCE is always used. The implicit and password grants are not supported, because they are no longer considered safe.

## More options

| Option | Meaning |
|---|---|
| `requireIssuer` | Refuse callbacks that do not name the issuer. `oidc.discover` turns it on where the provider supports it |
| `pushedAuthorizationEndpoint` | Send sign-in details directly to the provider instead of through the browser |
| `params` | Extra settings for every sign-in |
| `flowTtlSeconds` | How long the user has. Default 600 |
| `transport`, `clock` | See [Testing](07-testing.md) |
