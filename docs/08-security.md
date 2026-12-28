# Security checklist

The package checks everything that arrives from providers and browsers. It cannot see how you store things, so these are yours.

**Sign-in**

- [ ] Keep flows on the server, and delete each one before you call `finish`.
- [ ] Change the session ID when a user signs in.
- [ ] Mark session cookies `Secure`, `HttpOnly` and `SameSite=Lax`.
- [ ] Find accounts by issuer and subject together, never by email address.
- [ ] With Microsoft's shared tenants, set `allowedTenants`, or accept that any organisation can sign in.
- [ ] Ask users to sign in again before they add or remove a way to sign in, and tell them by email when it happens.

**Passkeys**

- [ ] Put a unique index on the credential ID.
- [ ] Use a random user handle, never personal data.
- [ ] Save the returned credential after every sign-in.

**Codes**

- [ ] Limit failed attempts per account.
- [ ] Save the step, or delete the recovery code, with a condition. Accept the code only if a row changed.
- [ ] Encrypt authenticator secrets, and keep the recovery key outside the database.

**Tokens**

- [ ] Encrypt refresh tokens in your database. They can be worth as much as a password.
- [ ] Do not log tokens, callback addresses or flows.
- [ ] In your API, require the scopes each action needs. A valid token alone is not permission.

## Report a vulnerability

Please do not open a public issue. Use "Report a vulnerability" on the repository's Security tab.
