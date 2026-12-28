# Authenticator apps and recovery codes

## Authenticator app codes

`gebauth.otp` makes and checks the six-digit codes that apps such as Google Authenticator show.

### Set it up for a user

```gb
import gebauth.otp as otp;

string secret = otp.generateSecret();
string address = otp.totpUri(secret, "Example", "ada@example.com");
```

Show `address` as a QR code, and `secret` as text for people who cannot scan it. Ask for a code before you turn it on, to prove
the app is set up. Encrypt the secret before you store it.

### Check a code

```gb
?int step = otp.verifyTotp(secret, code, now, afterStep: lastStep);
if (step == null) {
    # Wrong code. Count the failed attempt.
}
```

`now` is the time in Unix seconds, and `lastStep` is the step from the last accepted code, or -1. Save the new step with a
condition, and accept the code only if a row changed:

```sql
UPDATE users SET last_step = ? WHERE id = ? AND last_step < ?
```

Otherwise two requests at once could use the same code.

**Always limit failed attempts per account.** A code has only a million possible values.

`window` allows for clocks that disagree. The default of 1 accepts one code either side of the current one.

### Codes from a counter

Some hardware tokens count button presses instead of time:

```gb
?int next = otp.verifyHotp(secret, code, counter);
```

Store `next` as the new counter. `lookAhead`, 5 by default, allows for presses that were never used.

`OtpOptions` changes the algorithm, digits or period. Many apps ignore those settings, so keep the defaults unless you know what
your users have.

## Recovery codes

For users who lose their phone or passkey. Each code works once.

```gb
import gebauth.recovery as recovery;

let fresh = recovery.generate(key, userId);
# Show fresh.codes once. Store fresh.hashes.
```

`key` is a secret of at least 32 bytes, kept outside the database.

```gb
?string used = recovery.find(key, userId, code, hashes);
if (used != null) {
    # Delete that hash. Accept the code only if a row was deleted.
}
```

Codes look like `7KQ4M-X2RTC-9WHBN`. Case, spaces and dashes do not matter when they are typed. When a user asks for new codes,
delete the old hashes.
