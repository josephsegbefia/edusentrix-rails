# ED2-03-H1-H2 — Restore Dev Lab OTP Inspection

**Date:** 2026-12-08  
**Status:** Corrected — ready for owner retest

---

## Root cause

During ED2-03-H1 Dev Lab deliveries polish, OTP rows were intentionally replaced with the placeholder:

> “OTP ready for local verify (code held in secure payload)”

The simulated code was still encrypted in `CommunicationDelivery#secure_payload` and still decryptable. The regression was **UI-only**: the decrypted value was no longer rendered for reveal/copy. Challenge hashing, expiry, rate limits, single-use enforcement, and adapter security were unchanged.

---

## Correction

- Restored simulated OTP inspection on `/dev-lab/deliveries` for `otp.*` deliveries (registration, sign-in, invitation acceptance).
- Added **Reveal code** / **Hide code** (`secret-reveal` Stimulus) and **Copy code**.
- Show purpose, destination, creation time, and challenge state (**Active / Expired / Consumed / Locked**) with expiry.
- Invitation rows still expose full local invitation URL + copy.
- OTP plaintext remains out of delivery metadata; only the encrypted secure payload holds the inspection value.
- Dev Lab access restrictions unchanged (explicit local opt-in; unavailable on staging/production; non-local requests refused).
- External SMS remains disabled.

---

## Verification

| Check | Result |
|---|---|
| Browser: request sign-in OTP → Dev Lab reveal/copy → verify → workspace | **Pass** (`304839` used successfully; landed on `/workspace`) |
| Regression tests `test/integration/dev_lab_otp_inspection_test.rb` | **3 runs, 32 assertions, 0 failures** |
| Related OTP / Dev Lab / SMS tests | **Pass** |
| Brakeman `-w2` | **0 warnings** |
| Greenfield draft | **Preserved** (`country_configuration`, school name `Greenfield Academy`) |
| ED2-03-H1 improvements | **Preserved** |
| Screenshots | `docs/reports/screenshots/ed2-03-h1/devlab_otp_before_reveal.png`, `devlab_otp_revealed.png`, `devlab_otp_verified_workspace.png` |

---

## Owner retest

1. Hard-refresh the browser if needed (server on `:3000` left running).
2. Open `/sign-in`, request a code for a known number.
3. Open `/dev-lab/deliveries`.
4. Confirm purpose, destination, challenge state, **Reveal code**, **Copy code**.
5. Paste/enter the code on `/verify` and confirm authentication succeeds.

---

## Limits / non-goals

- No deploy, commit, push, or ED2-04 work.
- No real provider OTP exposure; inspection remains local Dev Lab only.
- No fixed/universal verification codes introduced.
