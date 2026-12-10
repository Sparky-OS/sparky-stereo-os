---
metadata:
  requires-packages: opensc
name: brazil-certificates
description: >-
  ICP-Brasil certificates on Linux: where the roots come from (ITI's root page, the ACcompactado zip, the SHA-512
  lists), which root versions are valid, revoked or expired, the v7 root signed with EdDSA over E-521 (SigEd521) and
  what OpenSSL, NSS, Java and GnuTLS accept, browsers and NSS databases (certutil, ~/.pki/nssdb), smart-card tokens
  (pcscd, libccid, opensc) and PJeOffice Pro. Load it for a question about a Brazilian government certificate, an e-CPF
  or e-CNPJ token, a site shown as untrusted under an ICP-Brasil root, Ed521 support, PJeOffice Pro that will not start, sign or
  see the system's certificates or a token, or its tray, settings page and Dolphin action, and for the tokens OAB's lawyers use;
  trust-store changes and token installers go to certificate-manager.
---

# ICP-Brasil certificates on Linux

**Check freshness first.**
Written on 2026-10-10.
The general [`sparky-stereo`](../sparky-stereo/SKILL.md) skill comes first.

## Working recipe

1. Identify the dated ITI bundle, published digest, pinned root and intended consumer; use public certificates only.
2. Verify the download and chain in isolation. Recheck expiry/revocation and implementation support for the current date before changing packages.
3. Return fingerprints, algorithm support and verification failures. The dated root list below is historical, not a current trust decision.

Written on 2026-10-10 from measurements; public material only.

## Where the certificates come from

- ITI publishes the current certificate authorities as one ZIP with its SHA-512 next to it (`acraiz.icpbrasil.gov.br/credenciadas/CertificadosAC-ICP-Brasil/ACcompactado.zip` and `hashsha512.txt`; 180 certificates on 2026-10-10), and the complete history including expired ones as `ACcompactadox.zip` with `hashsha512x.txt`.
- There is no machine-readable index or API; the hash protects against corruption, not against a hostile server, so **pin the roots' SHA-256 fingerprints** in the package and check every certificate's chain against them.
- ITI's HTTPS server does not send its intermediate certificate, so strict clients fail (curl error 60) on a stock Debian, and Debian ships no ICP-Brasil root. Complete the chain properly (the issuer from the AIA, verified to a trusted root); never switch TLS verification off.

## The roots

v1 and v2 expired; v3, v8 and v9 revoked (ITI's root page); v4 to v7 and v10 to v13 valid as of 2026-10-10. v6 signs with Ed448, which OpenSSL handles.

## v7: EdDSA over E-521

- v7's key and signature carry OID `1.3.6.1.4.1.44588.2.1` (an arc registered by Kryptus Information Security), with a 66-byte key: EdDSA over the curve E-521, permitted by ITI's algorithm standard DOC-ICP-01.01 (v6.0) alongside Ed448 and Brainpool.
- OpenSSL, NSS and GnuTLS do not implement it, so no ordinary Linux program validates a v7 chain today.
- **Verified construction** (v7's own self-signature checks out): PureEdDSA as in RFC 8032, with the curve E-521 (p = 2^521 − 1, d = −376014, the base point with y = 12, order 2^519 − 337554763258501705789107630418782636071904961214051226618635150085779108655765), points encoded as 66 bytes of y in little-endian with the low bit of x in the top bit, the domain string `"SigEd521" || 0x00 || 0x00`, and k = SHAKE256(dom || R || A || message) read over its **full 132 bytes**, little-endian, reduced mod the order.
- Pedro Albanese's [e521](https://github.com/pedroalbanese/e521) (ISC) has the right curve and encoding; its Go `Sign` and `Verify` used only the first 66 bytes of the hash, which is why they did not interoperate with ITI's root. ITI's current bundle has no certificate issued by v7, so the root's self-signature is the one real test vector for a certificate, and ITI's CRL for v7 (`LCRacraizv7.crl`, signed by the same key) is a second real signature. The fixes and tests go to Pedro one subject at a time: [the series recipe](../upstream-outreach/references/small-patch-series-to-a-go-library.md).

## Browsers, tokens and signers

- Firefox and Waterfox keep certificates in each profile's NSS database (`certutil`, or the `Certificates.Install` policy); Chromium in `~/.local/share/pki/nssdb`, with an existing `~/.pki/nssdb` taking priority. Debian's system store is `/usr/local/share/ca-certificates/` plus `update-ca-certificates`.
- A3 tokens and smart cards: `pcscd`, `libccid` and `opensc`, the PKCS#11 module registered in each NSS database (`modutil`). Proprietary middleware (SafeSign, SafeNet) is fetched on the user's machine, never mirrored; a community OpenSC driver for the G&D StarSign token exists ([starsign-driver](https://github.com/DiegoRibeirodeSouza/starsign-driver), LGPL-2.1).
- **PJeOffice Pro** (CNJ, built by TRF3; 2.5.16u): a ZIP with its own Java (Azul Zulu 8u382), a self-patching updater writing into its own folder, and no checksum file (CNJ's server keeps the SHA-256 in the object's metadata header `x-amz-meta-sha256`, equal to the file's). The edition's `sparky-pjeoffice` fetches it on the person's machine, checks it against a reviewed hash and integrates it into KDE: [PJeOffice Pro as the edition installs it](references/pjeoffice-installed.md).

## The tokens OAB's certificate uses, 2026-11-29

- **AC OAB** (`acoab.com.br`, run by Certisign) issues the lawyer's A3 e-CPF on the OAB card, on a token, or in the cloud; installation and support are Certisign's, whose own page says the A3 is installed from Windows with Chrome and used afterwards on macOS too.
- **OAB-DF's drivers page** (`oabdf.org.br/cava_drivers/`, entries of 2023-08-24, read 2026-11-29) lists only Windows and macOS files: SHODO (TRT10's signer, a Java jar), PJeOffice, VIDaaS Connect (Valid's cloud certificate), SafeSign and G+D StarSign CUT ("GD Burti"), DP Hash, SafeNet Authentication Client 9, and the readers SCR 3310, CardMan 3021 and PC USB-TR, whose links go to SafeSign IC 3.0.124 for Windows.
- **Certisign's media:** StarSign Crypto USB, CUT and CUT S (G+D, SafeSign), eToken Pro, 5100 and 5110 (SafeNet Authentication Client), Shell V3 (Gemalto), iKey; cards under SafeSign or Oberthur's AWP Manager (the Cosmo v7 IAS-ECC card is OpenSC 0.27.1's IAS-ECC driver's too); its readers are CCID, served by libccid without a driver.
- **On Linux, each in its maker's current version** (Sparky CA's Token software tab): SafeNet Authentication Client 10.9.4723, SafeSign Identity Client 4.7.0.0, DXSafe 2.0.4, WD Tokentool ICP 1.1.2-9; VIDaaS Connect has no Linux build (Windows 1.5.1, macOS 1.4.6). The table, the sources and the traps: [certificate-manager's token installers](../certificate-manager/references/token-installer-in-sparky-ca.md).

## PJeOffice and the token's software

PJeOffice Pro finds token modules through its signer4j library: a built-in list of paths (it names `/usr/lib/libeTPkcs11.so`, `libaetpkss.so.3`, `watchdata/ICP/lib/libwdpkcs_icp.so` and OpenSC's, not Dexon's `/etc/Dexon/DXSafe/libDXSafePKCS11.X64.so`), the person's own `list.a3` in `~/.pjeoffice-pro/pjeoffice-pro.config`, and the environment variable `PKCS11_DRIVER`, a folder holding a file named `pkcs11.so` (all three read in the 2.5.16u jar).
sparky-pjeoffice 0.1.1's launcher links the token module the hardware layer decided into `~/.local/state/sparky-pjeoffice/token-driver/pkcs11.so` and sets `PKCS11_DRIVER` for the signer, so a token's software installed from Sparky CA reaches PJeOffice without a path set by hand, and a removed one is no longer handed over; the person's file is never written, and p11-kit's proxy is never handed over (its trust module would show the system's certificate store as a token).
Its settings page shows that library and opens Sparky CA's Token software tab.
- **Symptom:** a token module set in `PKCS11_DRIVER` is not seen. **Cause:** signer4j resolves the variable as a folder and appends `pkcs11.so`, and drops a path that does not exist. **Fix:** a folder with a link named `pkcs11.so`. **Found by:** signer4j's `EnvironmentStrategy`, `IModuleExtension.defaultModule()` and utils4j's `Environment.resolveTo`, then the class names and strings of the 2.5.16u jar.

## PJeOffice Pro archive check, 2026-11-18

The [TRF3 user guide](https://pjeoffice.trf3.jus.br/pjeoffice-pro/docs/userguide.html) still linked Linux x64 version 2.5.16u.
Two independent HTTPS downloads from CNJ were byte-identical, 167505940 bytes, SHA-256 `6087391759c7cba11fb5ef815fe8be91713b46a8607c12eb664a9d9a6882c4c7`.
This is the same whole-archive digest measured on 2026-10-10, so there is no archive change to report between these checks.
The bundled `jre/release` identifies Azul Zulu 8.72.0.17, Java 1.8.0_382.
This locally calculated digest is an observation, not a checksum published by CNJ.
A future release must be fetched and checked again.

For an archive comparison, fetch twice into separate empty directories, compare the complete files and record each SHA-256 before extraction.
Equal whole-archive digests settle whether the launcher, updater settings or bundled Java changed; a version label alone does not.
Keep CNJ binaries out of distribution repositories and packages without an explicit redistribution grant.

[The installed integration, its proofs and traps](references/pjeoffice-installed.md); [runtime boundaries and the generated-fixture recipe](references/pjeoffice-runtime.md) record startup on Debian Java 21/25, the Java 28/OpenJFX module failure, the PKCS#11 export requirement, the private trust store and the updater permission check.
Component challenge verification is separate from a PJeOffice PDF or login-task qualification.

## Traps

- **Missing AIA intermediate (`curl error 60`):** ITI's HTTPS server does not send its intermediate certificate on a stock Debian install; fetch the AIA issuer verified to a pinned root instead of switching TLS verification off.
- **EdDSA over E-521 (v7 root):** OpenSSL, NSS and GnuTLS do not validate `SigEd521` today, and Pedro Albanese's Go `e521` library read only 66 bytes of SHAKE256 instead of the full 132 bytes.
- **`PKCS11_DRIVER` ignored by PJeOffice Pro:** `signer4j` treats `PKCS11_DRIVER` as a directory and appends `pkcs11.so`, dropping missing paths; point it to a directory containing a link named `pkcs11.so`, never to `p11-kit`'s proxy.
- **Installer and Java runtime traps:** Java 21/25 startup boundaries, OpenJFX module failures on Java 28 and token-installer specifics live in [the installed integration](references/pjeoffice-installed.md), [runtime boundaries](references/pjeoffice-runtime.md) and [token installers in Sparky CA](../certificate-manager/references/token-installer-in-sparky-ca.md).
