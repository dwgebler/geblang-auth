# Protect your own API

`gebauth.bearer` checks the access tokens that clients send to your API.

## Check a token

```gb
import gebauth.bearer as bearer;

let verifier = bearer.JwtVerifier({
    "issuer": "https://id.example.com",
    "audience": "https://api.example.com",
    "jwksUri": "https://id.example.com/jwks",
});
```

Create one verifier at startup and share it. It fetches the provider's keys when needed, and keeps them. `audience` is your
API's own name as the provider knows it, not a client ID.

```gb
import gebauth.errors as errors;

?errors.AuthError failure = null;
string token = bearer.tokenFrom(authorization) ?? "";    # the Authorization header
if (!token.isEmpty()) {
    try {
        let access = verifier.verify(token);
        access.requireScopes(["orders:read"]);
        # Go ahead for access.subject.
    } catch (errors.AuthError e) {
        failure = e;
    }
}
# Otherwise refuse, with this in the WWW-Authenticate header:
string header = bearer.challenge(failure, ["orders:read"]);
```

Refuse with status 403 when `failure.code` is `insufficient_scope`, and 401 for anything else.

An accepted token gives you `access.subject`, `access.clientId`, `access.scopes` and `access.claims`. For a token that a service
got for itself, the subject is usually the service, not a person.

| Option | Meaning |
|---|---|
| `requireType` | Default true. Set to false only if your provider does not mark access tokens with the type `at+jwt`; many older ones do not |
| `leewaySeconds` | Clock difference allowed. Default 30 |
| `transport`, `clock` | See [Testing](07-testing.md) |

## Tokens that are not JWTs

Ask the provider instead. This needs a client with an `introspectionEndpoint`:

```gb
let verifier = bearer.IntrospectionVerifier(client, "https://api.example.com");
```

It makes a request for every check, so it is slower, but it notices at once when a token is revoked. A `JwtVerifier` accepts a
token until it expires.

## Tell clients where to sign in

An API can publish which provider issues its tokens (RFC 9728), so that clients can find their own way:

```gb
let api = bearer.ProtectedResource({
    "resource": "https://api.example.com",
    "authorizationServers": ["https://id.example.com"],
    "scopes": ["orders:read"],
});
```

- Serve `api.metadata()` as JSON at `api.metadataPath`, without asking for a token.
- Use `api.challenge(failure, scopes)` in place of `bearer.challenge`, to lead clients there.
- `resource` must be exactly the address clients use, and the same as the verifier's `audience`.

## Protect an MCP server

Geblang's `mcp` module publishes the metadata and sends the header itself. Give it `api.metadata()`, and check the tokens:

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
