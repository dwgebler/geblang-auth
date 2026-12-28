# Errors

There are two kinds:

- **`gebauth.errors.AuthError`**: a sign-in, token or answer was refused. Expect these, and catch them.
- **`ValueError`**: your settings are wrong. These appear when you create a client, so you see them during development.

`AuthError.code` never changes its meaning, so you can test it, log it and count it. Messages never contain tokens or secrets.
Do not show the code to users: "The sign-in did not work. Try again." is enough.

`ProviderError` is an `AuthError` for when the provider itself said no. Its `code` is always `provider_error`. The provider's own
code is in `providerCode`, and its text in `description`. Both come from outside, so escape them if you ever show them.

```gb
import gebauth.errors as errors;

try {
    let login = client.finish(flow, query);
} catch (errors.ProviderError e) {
    bool cancelled = e.providerCode == "access_denied";
} catch (errors.AuthError e) {
    log.warn("sign-in failed", {"code": e.code});
}
```

## Signing in

| Code | Meaning |
|---|---|
| `state_mismatch` | The callback does not belong to this browser's sign-in. Often an old tab |
| `flow_expired` | The user took too long |
| `invalid_flow` | The stored flow is damaged, or for something else |
| `wrong_provider` | The sign-in was started with a different client |
| `issuer_mismatch` | The answer came from a different provider, or `issuer` is not written exactly as the provider writes it |
| `invalid_callback` | The callback lacks a code, or repeats a parameter |
| `nonce_mismatch`, `access_token_mismatch` | The ID token belongs to another sign-in |
| `login_too_old` | The user signed in longer ago than `maxAge` |
| `tenant_not_allowed` | The user's organisation is not in `allowedTenants` |
| `subject_mismatch` | The profile belongs to another user |
| `provider_error` | The provider refused. See `providerCode` |

## Reaching the provider

| Code | Meaning |
|---|---|
| `network_error` | No answer |
| `discovery_failed` | The provider's configuration could not be read |
| `keys_unavailable` | Its signing keys could not be read |
| `invalid_response` | Its answer made no sense |
| `unsupported` | The provider, or this client's settings, lack what you asked for |

## Tokens

| Code | Meaning |
|---|---|
| `token_expired`, `token_not_yet_valid` | Check your server's clock if these are frequent |
| `audience_mismatch` | The token is for another client or API |
| `insufficient_scope` | The token is good, but does not allow this |
| `invalid_token` | The provider says the token is not active |
| `unsupported_token` | Another kind of token, such as an ID token sent to an API |
| `malformed_token`, `invalid_claim` | Not a usable token |
| `bad_signature`, `unknown_key`, `algorithm_not_allowed` | Not signed by a key the provider publishes |

## Passkeys

| Code | Meaning |
|---|---|
| `challenge_mismatch` | The answer belongs to another request |
| `origin_mismatch` | The page's address is not in `origins`. Check for `www` and the port |
| `rp_mismatch` | The passkey is for another domain |
| `wrong_ceremony` | A sign-in answer was sent to registration, or the reverse |
| `credential_mismatch`, `user_mismatch` | Not the passkey, or the user, that was asked for |
| `user_not_present`, `user_not_verified` | The user did not confirm, or gave no PIN or biometric where one is required |
| `sign_count_regressed` | The key may have been copied |
| `untrusted_authenticator` | The device's model is not accepted |
| `malformed_response`, `invalid_key`, `bad_signature` | The answer is damaged or forged |
| `invalid_attestation`, `unsupported_attestation`, `invalid_metadata` | The device's certificate, or the FIDO list, could not be accepted |

If a user cancels, the browser reports it to your JavaScript and nothing reaches your server.
