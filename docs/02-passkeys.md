# Passkeys

Passkeys let people sign in with a fingerprint, face, PIN or security key. There is no password to steal, and they do not work
on a look-alike site. [examples/passkeys.gb](../examples/passkeys.gb) is a complete site you can run.

## Describe your site

```gb
import gebauth.webauthn as webauthn;

let site = webauthn.RelyingParty({
    "id": "example.com",
    "name": "Example",
    "origins": ["https://example.com", "https://www.example.com"],
});
```

`id` is your domain. **Choose it carefully: changing it later makes every passkey useless.** Passkeys made for `example.com`
also work on its subdomains, but only on the addresses you list in `origins`. For development, use `"localhost"` and
`"http://localhost:8080"`; browsers do not accept `127.0.0.1`.

## Serve the script

Browsers and servers write passkey data differently. `browser.SCRIPT` is a JavaScript module that converts between them. Serve
it from your site as `text/javascript`:

```gb
import gebauth.webauthn.browser as browser;

let script = browser.SCRIPT;    # serve at, for example, /passkeys.js
```

It exports `register(options)`, `signIn(options)` and `supported()`.

## Add a passkey

The user should already be signed in, and have signed in recently.

```gb
let start = site.beginRegistration(
    user.publicId,
    user.email,
    displayName: user.name,
    existing: passkeysOf(user)
);
session["passkey"] = start.flow.toDict();
# Answer with start.options as JSON.
```

On the page:

```js
import { register } from "/passkeys.js";

const options = await (await fetch("/passkeys/start", { method: "POST" })).json();
const answer = await register(options);
await fetch("/passkeys/finish", { method: "POST", body: JSON.stringify(answer) });
```

Then check the answer:

```gb
let saved = session["passkey"] as dict<string, any>;
session.remove("passkey");
let credential = site.finishRegistration(webauthn.Flow(saved), answer);
savePasskey(user, credential.toDict());
```

- **`publicId` is a random ID,** at most 64 bytes, that never changes. It is stored on the user's device, so never use an email
  address.
- **`existing`** stops the same device being added twice.
- **Store every field** of `credential.toDict()`, with a **unique index on `id`**. That index stops one passkey belonging to two
  accounts. `webauthn.Credential(dict)` restores it.
- **Delete the flow before `finish`,** so that it works only once. It expires after five minutes.

## Sign in

```gb
let start = site.beginAuthentication();
session["passkey"] = start.flow.toDict();
# Answer with start.options as JSON. On the page, call signIn(options).
```

The user picks a passkey, and that tells you who they are:

```gb
let saved = session["passkey"] as dict<string, any>;
session.remove("passkey");
let stored = findPasskey(webauthn.credentialId(answer));    # refuse if there is none
let result = site.finishAuthentication(webauthn.Flow(saved), answer, stored);
updatePasskey(result.credential.toDict());
# Sign in the owner of `stored`.
```

- **Save `result.credential` every time.** It holds the new use count.
- **`result.userVerified`** is true when the user gave a PIN, fingerprint or face. The passkey then counts as two factors, and
  you do not need to ask for another code.
- **`result.signCountRegressed`** can mean a security key was copied. Set `rejectSignCountRegression` to refuse such a sign-in.

### Offer passkeys in the sign-in form

Browsers can suggest passkeys as the user clicks into the email field:

```html
<input name="email" autocomplete="username webauthn">
<script type="module">
  import { signIn } from "/passkeys.js";
  const answer = await signIn(options, { autofill: true });
</script>
```

### Confirm a user you already know

Before a sensitive action, or as a second factor, pass that user's passkeys:

```gb
let start = site.beginAuthentication(passkeysOf(user));
```

An empty list is refused, because it would let anyone's passkey answer.

## Options

| Option | Meaning |
|---|---|
| `userVerification` | `"required"`, `"preferred"` (default) or `"discouraged"`: whether to ask for a PIN or biometric |
| `timeoutSeconds` | How long the user has. Default 300 |
| `topOrigins` | Other sites that may show yours in a frame. None by default |
| `algorithms` | Accepted key types, as COSE numbers. Default EdDSA, ES256 and RS256 |
| `rejectSignCountRegression` | Refuse a key that may have been copied. Default false |
| `attestation`, `attestationRoots`, `requireTrustedAttestation` | See below |

`beginRegistration` also takes a dict of options as its last argument: `userVerification`, `residentKey`,
`authenticatorAttachment` and `hints`. These are WebAuthn's own settings.

## Accept only certain devices

Most sites should skip this. It is for organisations that must know which model of security key is in use.

```gb
import gebauth.webauthn.metadata as metadata;

let models = metadata.Metadata(blob, [rootCertificate]);
let site = webauthn.RelyingParty({
    "id": "example.com",
    "name": "Example",
    "origins": ["https://example.com"],
    "attestation": "direct",
    "attestationRoots": models.roots,
    "requireTrustedAttestation": true,
});
```

`blob` is the FIDO Alliance's list of models, from <https://mds3.fidoalliance.org/>. Download it yourself, keep a copy, and
replace it before `models.nextUpdate`. Get the root certificate separately. Models reported as compromised are refused. Most
passkeys on phones and laptops do not identify themselves, so they are refused as well.
