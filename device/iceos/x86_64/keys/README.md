# IceOS release trust root

Place only the Base64-encoded X.509 SubjectPublicKeyInfo DER public key for the IceOS Ed25519 release signer at:

`iceos-release-ed25519.pub`

The product makefile copies this file into `/system/etc/security/iceos-release-ed25519.pub` when it exists. If it is absent, IceUpdater rejects all OS bundles.

The `key_id` in each signed update manifest must be the SHA-256 hex fingerprint of the decoded DER public-key bytes.

## Key handling requirements

- Generate and retain the Ed25519 private signing key offline, under the release maintainer's control.
- Never commit, upload to GitHub Actions, or include the private key in an image or update package.
- Keep a separately protected recovery copy of the private key and document a controlled rotation/revocation process.
- Commit only the public key after its fingerprint has been independently checked.
- Do not use a development/test key as the Stable release trust root.
- A public key committed to this directory becomes part of the trust base of every image built from that revision; changing it requires a deliberate release-key rotation.

No production key is currently provisioned in this repository.
