# Testing and the network

## Answer requests from memory

Every request to a provider goes through a `Transport`. Pass your own to test without a network:

```gb
import gebauth.oauth2 as oauth2;
import gebauth.transport as transport;
import io;

class FakeProvider implements transport.Transport {
    func send(string method, string address, dict<string, string> headers, string body): transport.HttpReply {
        return transport.HttpReply(200, "{\"access_token\": \"abc\", \"token_type\": \"Bearer\", \"expires_in\": 60}");
    }
}

let client = oauth2.Client({
    "clientId": "my-app",
    "clientSecret": "secret",
    "tokenEndpoint": "https://id.example.net/token",
    "transport": FakeProvider(),
    "clock": func(): int { return 1000; },
});
let tokens = client.clientCredentials();
io.println("${tokens.accessToken} expires at ${tokens.expiresAt}");
```

Output:

```text
abc expires at 1060
```

`clock` returns the time in Unix seconds, so a test can also check what happens when something expires. Clients, verifiers and
`RelyingParty` all take it.

A transport can also add a proxy, metrics or retries. It must not follow redirects, because that could send your secret to
another server. Throw `AuthError("network_error", ...)` when there is no answer.

## Change the network limits

```gb
let carrier = transport.HttpTransport({
    "timeoutMs": 5000,
    "maxResponseBytes": 200000,
    "blockPrivateNetworks": true,
});
```

The defaults are 10 seconds and 1 MiB. `blockPrivateNetworks` refuses addresses inside your own network. Turn it on when users
can choose which provider to use.
