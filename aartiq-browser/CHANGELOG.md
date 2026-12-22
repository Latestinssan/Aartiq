# Aartiq Browser - Recent Changes

## Version 0.3.10 — Latest model catalog, OpenRouter / DeepSeek / Mistral / Vercel AI Gateway / LM Studio

### New providers
- **OpenRouter** (one key for hundreds of models), **DeepSeek**, **Mistral AI**, **Vercel AI Gateway** and **LM Studio** (local OpenAI-compatible server, no key) across the main process, streaming engine, model discovery, app store and settings UI.
- Live model discovery for each new provider, with OpenRouter's public catalog working even before a key is added.
- Per-provider API keys are stored in the OS keychain like the existing providers; LM Studio needs only its base URL (default `http://127.0.0.1:1234/v1`).

### Latest models
- Model registry refreshed against the live OpenRouter catalog and provider docs (December 2026): Gemini 4 Carbon / Neon / Helium, GPT-6.x family, Claude 5.6 family, Grok 4.7, DeepSeek V4 / V4.1, Mistral 5 and more.
- Deprecated defaults (GPT-4o, Claude 3.x, Gemini 1.5/2.0) replaced across the AI engine, model selector, automation settings and setup guides.

### Intelligence settings
- The **AI Provider** section now shows a real provider picker wired to the active provider instead of static Apple Intelligence text.
- Added configuration panels for OpenRouter, DeepSeek, Mistral, Vercel AI Gateway and LM Studio with live catalog refresh and manual override.
- Setup guide and welcome screen now list the new providers and current Gemini models, including an LM Studio quick-start.


## Version 0.3.8 — Local listener authentication and shell approval defaults

### New features after the beta

#### Master PIN, permanent sync auth, dual-gate mobile approvals, unified sessions (#22)
- Master PIN (PBKDF2-SHA256, 600,000 iterations for new records; records created at the earlier 100,000-iteration cost carry no cost field, verify at that stored cost, and are re-hashed to 600,000 on first successful unlock — desktop and mobile alike) stored in the native OS keychain — Electron `safeStorage` → Apple Keychain / Windows DPAPI / Linux Secret Service on desktop, Android Keystore on mobile; only salt, hash and the cost the hash was derived at cross the sync channel; five consecutive failures trigger a 10-minute lockout.
- First pairing mints a 256-bit permanent token; Wi-Fi and cloud reconnects validate it without a code or an approval again, and the paired-device ledger survives restarts. Live sessions ride on short-lived tokens (see Security after the beta).
- The 📱 Mobile button delegates an execution plan to a paired phone — risk tiers with factors and mitigations, authorised only by both gates (Master PIN and Android screen lock / biometrics) — resolved in real time over IPC + WebSocket.
- Unified session manager: tabs, history, tasks and permission decisions streamed live and persisted atomically to OS application data; native device names and hardware models on both sides.

#### The Firebase device bridge (#22)
- Each device publishes its P2P id at `devices/<uid>/<deviceId>/p2pId`, the peer reads it back and signals land in `p2p_signals/<uid>/<p2pId>`, so two devices signed into the same Google account need no manual address exchange. Both derive the pairing master key from `pairing/<uid>/masterKey`, and a signal that does not verify against it is dropped, not passed through. Permission requests relay through Firebase when the phone is not on the LAN.

### Security

#### Local listeners require a credential
- The MCP browser bridge (port 3001) now binds `127.0.0.1` by default instead of every network interface. Exposure over LAN/Tailscale is a setting, off by default, and still requires the token.
- Every route on the three tokened local listeners — the MCP bridge, the agent API and the native bridge — including SSE and every POST route, now requires a server-generated token, read-or-created in a mode-0600 file in the home directory (`~/.aartiq-mcp-token`, `~/.aartiq-agent-token`, `~/.aartiq-token`) so a configured client keeps working across restarts; the route that previously accepted a caller-chosen token is gone. WiFi sync authenticates every sync action — unpair included — with short-lived access and refresh tokens bound to the device, and the background task service requires its auth token on all file endpoints. The README listener table states the current terms.
- Requests are validated against the `Host` header (loopback host and that listener's own port) and any browser `Origin` must be on an allow-list of the app's own origins.
- Pairing no longer completes merely because a client opened the SSE stream. Reaching the stream already requires the token.
- The wildcard CORS header was replaced by reflecting an `Origin` that has already been accepted.
- The same checks apply to the Agent API HTTP server and the native macOS bridge, whose CLI token already existed but which no route previously read. `x-agent-id` remains an identifier, not an authenticator.
- `remote` must now be a real boolean; a config containing `"remote": "false"` no longer opens a listener to the network.
- Rejections are logged with the reason, method and path. No token value is logged.

#### Shell commands no longer auto-run
- Removed the unconditional startup grants for low and medium shell commands (8h TTL). Because every non-destructive command was classified medium, those grants meant `cp`, `mv`, `mkdir`, `npm`, `git`, `curl` and `osascript` ran with no prompt for eight hours after each launch.
- Auto-approval is now the `autoApproveLowRiskShell` setting, default off, and covers read-only commands only. Medium-risk commands prompt every time.
- `autoApproveMidRisk` no longer applies to shell commands; it still applies to MCP tool actions.
- Explicit grants created in Settings → Permissions are not affected.

#### Risk classifier
- The classifier gained a `low` tier. It previously returned `high` for a destructive pattern and `medium` for everything else, so `low` was never produced for a shell command.
- The per-command table now lives in one file read by both the classifier and the documentation generator, so the two cannot drift apart.
- Network-capable and script-capable commands (`curl`, `wget`, `npm`, `npx`, `git`, `node`, `python`, `osascript`, …) are not `low`. An unrecognised command is `medium`, never `low`. A command line containing a URL is never `low`. `chmod` remains `high`.

#### "Allow Always" scope
- Always grants were keyed on the first word, so one answer authorised every later invocation of that binary. Grants are now keyed on the whole command line.
- Always grants are no longer offered for network-capable, script-capable and destructive commands, or for anything with a URL in its arguments. Allow Once is always available.
- Eligibility is an allow-list: a grant requires a binary present in the classifier's table, so an unclassified command is offered Allow Once only. Such a command is `medium` precisely because nothing is known about it. `cp`, `mv`, `mkdir` and `touch` keep exact-match grants.
- Every grant expires after 30 days. An expired grant is swept with an audit-log entry and the dialog asks again; grants written before lifetimes existed get a full first lifetime from the upgrade that introduced them.
- Existing grants migrate on first load: eligible ones are kept and narrowed to the exact command line; network-capable, script-capable and destructive ones are dropped with an audit-log entry, as are grants for unrecognised binaries.

#### Token header accepted by the shipped clients
- The native macOS bridge and the CLI send `X-Aartiq-Native-Token`. The first cut of the gate did not read that header, so every native-bridge request was answered with 401 after upgrade. It is accepted now, alongside `Authorization: Bearer`, `X-Aartiq-Token` and `?token=`.
- The header list is pinned by a test that reads the shipped clients rather than a copy of their header, so a client that changes what it sends fails the suite instead of the app.

#### Android signing key and Firebase config were committed to a public repository
- The release upload keystore was committed in plaintext at `flutter_browser_app/android/app/keystore-base64.txt`. Because the repository is public, the key has been extractable by anyone since it was created. **The key has been rotated**, and `GOOGLE_SERVICES_JSON` was updated to match. Untracking the file does not close a hole for anyone who already cloned; rotation does.
- Two ignore rules were wrong, which is why the file stayed tracked after an earlier commit claimed to have gitignored Firebase config: `.gitignore` matched `ios/Runner/GoogleService-Info.plist` while the file lives at `ios/GoogleService-Info.plist`, and nothing covered `keystore-base64.txt` because the existing patterns only matched `*.jks` and `*.keystore`. Both files remain on disk locally; only tracking was removed, and CI still generates them from secrets.
- **Across the key change, an existing sideloaded install must be uninstalled once before the new build will install — the open question is now settled: Aartiq is not distributed through Google Play.** There is no Play account, so Play App Signing was never in the picture and there is no Play Console to check: release APKs are signed directly with the (now-rotated) upload key, and Android refuses an in-place update whose signer differs from the installed app. Installs made with the pre-rotation key therefore reject the post-rotation APK and need one uninstall plus reinstall; installs made after the rotation are unaffected. (The released notes still carry the original "check the Play Console" hedge — they record what was known then.)
- The Android keystore remains retrievable from git history. A history purge would not help anyone who already cloned, so it was left out of scope deliberately.

#### An approval ticket could be redeemed twice
- `consumeTicket` in `src/lib/approval-gate.js` is async, and its only `await` sat between the check that a ticket was unconsumed and the mark that consumed it, so every simultaneous redemption passed the check and all reported success — eight simultaneous redemptions of one ticket returned eight successes.
- The claim now happens above the first `await`. JavaScript runs synchronous statements without interleaving another async caller, so deleting the ticket there is the atomic claim. The hash check still runs afterwards and a mismatch still fails closed.
- **This module has no callers and is not a documented feature, so no user was affected and this is not a live vulnerability.** The approval path the app actually uses is `src/core/approval-ticket-manager.js`, whose `redeemTicket` is fully synchronous and so has no interleaving point; two tests now assert that eight simultaneous redemptions yield exactly one success, so an `await` cannot be introduced there unnoticed.
- One deliberate behaviour change: a concurrent `peekTicket` now reports `APPROVAL_INVALID` during the consume window where it previously reported `valid`.
- Still open: ticket ids combine a per-instance counter with `Date.now()` while the ticket store is module-level, so two `ApprovalGate` instances built in the same millisecond mint identical ids. Left unchanged rather than folded into a security fix.

#### Native-bridge permission writes go through the permission store (#33)
- The native bridge's grant and revoke routes read and updated their own in-memory copy of the grant list, so a bridge grant never reached `PermissionStore` — no audit-log entry, no lifetime, and no effect on the store the approval dialogs read. This was a real bypass: `bridge-client` grants were meant to be ordinary grants.
- The routes now call `permissionStore.grant` / `permissionStore.revoke` like every other writer (extracted to `src/lib/native-bridge-permission-routes.js`), so bridge grants are audited and expire like the rest. An unknown permission level now fails closed with a 500 instead of defaulting to an allow.
- Regression tests in `tests/native-bridge-permissions.test.js`, including the lost-update case where a bridge write used to clobber a store change made between the route's read and write.

### Fixed

#### The desktop app could not start on Linux
- `setupLinuxIPCHandlers()` registered five `linux:` IPC channels that `main.js` then registered again at module scope. Electron's `ipcMain.handle` throws on a second registration of a channel, the call was not wrapped, and it ran at module top level — so **on Linux the main process stopped executing at `linux:notify`, before the window was created**, and the four registrations after it never happened. macOS and Windows were unaffected, which is why it went unnoticed.
- `main.js`'s copies are the ones kept rather than the module's, because they carry a `process.platform !== 'linux'` check answering `{ error: 'Not Linux' }` on the other two platforms where `setupLinuxIPCHandlers()` never runs. Removing those instead would have traded a Linux-only crash for every `preload` invoke on macOS and Windows rejecting with `No handler registered`.
- This also made the defect testable for the first time: `linux-integration.js` named a parameter `interface`, a reserved word in strict mode and therefore in every Jest module, so the file could not be loaded by the test runner at all.
- Not confirmed by booting the AppImage. The fix is backed by `tests/linux-ipc-registration.test.js` and by reading the two registration sites.
- Five `linux:` channels are registered once and invoked by nothing. Fixing the crash removed the duplication, not the dead channels.

#### iOS could not initialise Firebase at all
- `GoogleService-Info.plist` was never referenced by `Runner.xcodeproj`, so it was never copied into `Runner.app`. `Info.plist` carries no inline keys and `AppDelegate.swift` initialises nothing, so `Firebase.initializeApp()` had nothing to configure from and **iOS sign-in could not work**.
- `PRODUCT_BUNDLE_IDENTIFIER` was `com.aartiq-com.aartiq` while the plist declares `com.aartiq`, which Firebase treats as fatal. Now aligned across Debug, Release and Profile.
- The deployment target is raised to 15.0, with a `post_install` hook forcing every pod target to match. Xcode 27 refuses to build any target below 15.0 and the pods still declared 9.0 to 13.0, so the build failed before compiling a file. **This drops iOS 13 and 14 support.**
- Verified: the debug build succeeds, the built `Runner.app` contains the plist, its `BUNDLE_ID` matches the app's `CFBundleIdentifier`, and all 14 plist keys are identical between source and bundle.

#### Flutter version numbers had stopped moving
- `pubspec.yaml` had drifted to `0.3.5+10` against a `package.json` at `0.3.7`, and no workflow passed `--build-number`, so `versionCode` stayed pinned at **10** across v0.3.5 to v0.3.7 — which is what turned each Play upload into a fresh version-code conflict. `sync-version.ts` now rewrites pubspec's `version:` from `package.json` and derives the build number from semver, and `auto-tag.yml` fails the release if the two disagree.

#### Approval tickets were hardened further (#17)
- Ticket ids come from a module-global counter plus the timestamp, so two gate instances built in the same millisecond no longer mint the same id. Inputs hash over a recursive canonical JSON (arrays, numbers, booleans, null): an equivalent input with a different key order still matches, a different input still fails closed. Consumed tickets carry a TTL with periodic cleanup, and a concurrent-consume regression test pins the claim.

#### Closing the desktop control window no longer strands the phone (#22)
- The pairing code was regenerated on every desktop start, so a phone holding the previous code was answered "Invalid pairing code" after each relaunch, and sync events addressed to the window captured at registration time were what disconnected mobile clients when the control window closed. The pairing code now persists in the app store and handlers resolve the live window at send time.

#### Waiting for AI output could hang forever (#22)
- `send-prompt` reported success while `remote-ai-prompt` never reached the renderer, so the phone waited for output that could never arrive. Events now follow the live window, and the regression test fails the send when the renderer was never reached.

#### A failed cloud-sync write looked like success (#31)
- `CloudSyncService` fired Firebase `update()`, `set()` and `onDisconnect().update()` promises without awaiting or catching them, so a write rejected by the security rules, by quota, or while offline left Settings → Sync showing a synced state that did not exist. The electron-updater path already surfaced its errors; these writes did not.
- Every such write now reports through `_reportSyncError` → a `cloud-sync-error` IPC event → the Sync settings page, on both load paths (the TypeScript source and its regenerated `.js` twin). Failures are visible where the user looks, not only in the main process log.
- `tests/cloud-sync-error-surface.test.js` covers both load paths (13 cases).

### Documentation
- The risk tier table, test counts and live repository figures published by the docs generator are now read from the same source files the runtime reads, and `npm run docs:check` fails when a published number or a security claim disagrees with the code. The gate is not yet wired into a workflow, so it only protects a commit when someone runs it.
- The published feature pages had drifted from the source. Eight claims on the Cloud Sync page described behaviour the sync service does not have: a three-tier Read Only / Standard / Trusted permission ladder, mDNS discovery, a 60-second pairing timeout, transfer and per-item size ceilings, an audit trail, automatic conflict resolution, and an encryption guarantee attributed to a `shared-keychain.js` file that does not exist. All eight are corrected, and the true encryption claim is kept and made more precise — the page now says plainly that the local WebSocket is not covered by it.
- `tests/docs-sync-match-source.test.js` enforces that correction with 17 assertions reading both the rendered page and `src/lib/WiFiSyncService.ts`, stripping comments before matching so documenting a removed claim does not trip the gate. Before the fix **12 of its 15 assertions failed**; the 3 that passed were the true encryption claims.
- Still unproven and published as such: four features are marked `works` with neither a test nor a signed-off manual check (`apple-intelligence.generate-image`, `apple-intelligence.summary`, `http-api.native-bridge`, `keyboard.global-hotkeys`), one manual check (`siri.appintents`) is unsigned, and 18 further rows await a maintainer decision.

- The audit is published: `docs-audit/` now carries the final report beside `mismatch-inventory.md` — exact counts per pull request, the flagged security behaviour changes, what could not be verified from the repository, and what is left for the maintainer (#21).
- Corrected landing claims are gated against the source: `tests/docs-listener-claims-match-source.test.js` derives tool counts from `tools.ts` and `server/index.js` at test time, the CHANGELOG listener scope is pinned to "three tokened local listeners", the extension-signature line cites the fail-closed call site and the skipped-suite CI gap, and `release_notes/v0.3.4.md` keeps its historical wording with a correction annotation (#14).
- The security page was rewritten for this build — the narrowed allowlist and deny list, real biometrics with accurate dialog labels, the Master PIN keychain and the remote-shell ticket flow (#23).
- The v0.3.8 claims that later pull requests had made stale were refreshed (#34): per-process listener tokens, the "carry no token" phrasing, the mcp-remote URL token claim, and "permanent grant" wording — every grant now expires after 30 days.
- The audit records now say plainly which of them no longer hold (#35): `docs-audit/security-defaults-verification.md` opens with a supersession status table, and `pdf-sync-bind-address.md` separates what shipped (token and Host checks) from what is still open (explicit Origin rejection).
### Behaviour changes users may notice
- Phone/laptop file sync now needs `AARTIQ_SERVICE_HOST=0.0.0.0` (or a LAN address): the background task service and PDF sync listener bind loopback by default (#15).
- The Claude Desktop config passes the session token to `mcp-remote` in an `Authorization: Bearer` header (`--header`, with the value supplied through `${AARTIQ_MCP_AUTH}` so it appears neither in the config file nor in the process arguments); a `?token=` URL written by an earlier build is still accepted, but Auto-Configure now writes the header form. The token is read-or-created in `~/.aartiq-mcp-token` (mode 0600), so a configured client keeps working across restarts.

### Testing
- `tests/local-server-auth.test.js` (44 cases, real sockets), `tests/shell-command-tiers.test.js` (193 cases), `tests/shell-approval-defaults.test.js` (61 cases).
- `tests/approval-gate-concurrency.test.js` (11 cases), `tests/linux-ipc-registration.test.js` (6 cases), `tests/docs-sync-match-source.test.js` (17 cases).
- `tests/native-bridge-permissions.test.js` (9 cases), `tests/cloud-sync-error-surface.test.js` (13 cases), `tests/benchmark-smoke.test.js` (5 cases).
- TypeScript is type-checked in CI (#32): a `typecheck` job running `npx tsc --noEmit` joins the Jest workflow, because Jest transpiles through swc and the Electron build never runs `tsc` — a type error had no gate anywhere. Baseline at merge: 0 errors across 273 files.
- The security-critical hot paths have a reproducible benchmark harness (#36): `npm run bench` drives fixed corpora through warmup and five repetitions with median/spread reporting, protocol documented in `BENCHMARKS.md`. CI deliberately gates harness validity only — no absolute timing thresholds.
- Full suite on this tag: **1342 passed, 26 skipped, 0 failed**, 57 suites passing (1 skipped) of 1368 declared.

Full detail, including what was deliberately left unfixed, is in
`release_notes/v0.3.8.md` and `aartiq-browser/docs-audit/security-defaults-verification.md`.

---

### Every change in v0.3.8

22 merged pull requests in v0.3.8. The first 11 landed between `v0.3.7` and the `v0.3.8-beta.1` tag (#5 was drafted and closed without merging); the rest landed between that beta and this tag.

| PR | Merged | Title |
|---|---|---|
| #1 | 2026-10-04 | security: authenticate the local listeners and stop auto-granting shell commands |
| #2 | 2026-10-04 | fix: accept the credential header the shipped CLI and native panels send |
| #3 | 2026-10-04 | docs: generate the tier table from the classifier and gate the security defaults |
| #4 | 2026-10-04 | security: rotate Android upload key, untrack leaked keystore + Firebase config |
| #6 | 2026-10-04 | fix(ios): bundle GoogleService-Info.plist so Firebase can initialise |
| #7 | 2026-10-04 | build: prepare v0.3.8 |
| #8 | 2026-10-04 | docs: make the feature docs falsifiable, and close the Genmoji triage item |
| #9 | 2026-10-04 | test(docs): gate the Cloud Sync page against the sync service |
| #10 | 2026-10-04 | fix(linux): stop registering five IPC channels twice at startup |
| #11 | 2026-10-04 | fix(approval): make a ticket claim atomic so it cannot be redeemed twice |
| #12 | 2026-10-04 | docs: complete the v0.3.8 release notes |
| #13 | 2026-10-04 | docs: rewrite the v0.3.8 notes in the house style |
| #14 | 2026-10-04 | docs: fix the flagged mismatches and gate the corrected claims |
| #15 | 2026-10-04 | fix(network): bind file-sync listeners to loopback and split the shared 46203 port [security behavior] |
| #16 | 2026-10-04 | test(approval,linux): mutation-record the B1/B2 fixes and de-flake the gate test |
| #17 | 2026-10-04 | fix(approval-gate): prevent double redemption, harden canonicalization |
| #18 | 2026-10-04 | fix(licence,files): ship Apache-2.0 everywhere and finish the Comet → Aartiq file names |
| #19 | 2026-10-04 | Agent page tools and claim-level research verification |
| #20 | 2026-10-04 | fix(permissions): refuse system roots in the directory allowlist (M12) — FLAGGED security behavior change |
| #21 | 2026-10-04 | docs: add the audit final report |
| #22 | 2026-10-04 | feat: Master PIN in Native OS Keychain, Permanent Sync Auth, Dual-Gate Mobile Biometrics & Unified Sessions |
| #23 | 2026-10-04 | fix(security): resolve four security issues (remote shell, allowlist, sync auth, biometrics) |

### Commits, `v0.3.7..v0.3.8-beta.1`

37 commits.

```
c38ecacd  docs: complete the v0.3.8 release notes (#12)
72085f01  fix(approval): make a ticket claim atomic so it cannot be redeemed twice (#11)
ee10f21b  fix(linux): stop registering five IPC channels twice at startup (#10)
9ccf91e7  test(docs): gate the Cloud Sync page against the sync service (#9)
57b70fc0  docs: make the feature docs falsifiable, and close the Genmoji triage item (#8)
0c2da24d  Merge pull request #7 from Latestinssan/release/v0.3.8
99dc5b60  docs: publish the v0.3.8 release notes and changelog entry
6018c001  build: set the release version to 0.3.8
2155d23e  Merge pull request #3 from Latestinssan/docs/align-with-security-defaults
4ab7bb35  docs: resync the ci block for the regenerated counts and the corrected note
3ddd303f  fix(ios): bundle GoogleService-Info.plist so Firebase can initialise
38e29ea7  docs: resync the risk table for the allow-list grant rule
d959170b  docs: publish the allow-list rule, not just the deny-list
eda19ff9  security: require a classified binary before offering "Allow Always"
c1b154ee  docs: resync the generated blocks from the corrected SSOT
e03f0272  build: exercise every new docs:check rule by publishing the wrong sentence
520d9955  build: stop deriving doc paths from a directory name
3a76370d  build: resolve the landing repository from one variable in every docs script
2ffe6c70  docs: add the generator that reads the tier table out of the classifier
f9722c60  fix: accept the credential header the shipped clients actually send (#2)
18ee0b24  build: derive the Flutter version from package.json, gate it in CI
56857eef  security: untrack leaked signing key and Firebase config
e2ea6fe5  security: authenticate the local listeners and stop auto-granting shell commands
63baa5ee  docs: release note, changelog entry, and issue drafts for the defaults change
84c2a351  security: two fail-open defaults found in the same audit
1e4d8a24  security: stop auto-granting shell commands; scope "Allow Always" to one command
fd0ba455  security: authenticate the local listeners and bind the MCP bridge to loopback
fb19f913  docs: verify security defaults before changing them
ecc82f53  docs: add a consistency gate and generate the facts the docs repeat
12e7231f  docs() Update Permission Workflow
ed3023b5  docs(): Revise project status and maintenance model details
e0f52f4f  docs: README jest numbers from green run + Windows sandboxing update
acc703ae  test: jest-circus has no this.skip - use conditional it.skip for automation
5b96855d  test: fix automation skip (arrow fn this) + disable hanging CRX verifier suite
f6d23a92  docs: README version badge/current-release/release-notes -> v0.3.7
4b168473  ci: fix Windows AppContainer AVE + full-suite hang/ESM and automation availability
5a6fbacd  ci: jest tests manual-only via workflow_dispatch (no push/PR triggers)
```

### Licensing

- `aartiq-browser/LICENSE.txt` now carries Apache-2.0, byte-identical to the repository root `LICENSE`, so the Windows NSIS installer, the `package.json` `license` field, and the repository all present the same licence. The restrictive EULA it replaced is preserved verbatim in `docs-audit/licence-decision.md`. `docs:check` rule (j) and `tests/licence-audit-rename.test.js` keep the copies in agreement.

### Changed

- User-visible files named after Comet are Aartiq now: the permission audit trail migrates `comet-audit.jsonl` → `aartiq-audit.jsonl` on first load (an existing new file is never overwritten), and chat exports default to `aartiq-chat-<timestamp>.txt` / `.pdf`, with the session export using `aartiq-chat-session-<timestamp>.txt`.

### Security after the beta

- The background task service (3999) and the PDF sync server now bind `127.0.0.1` by default instead of `0.0.0.0`. `AARTIQ_SERVICE_HOST` is the explicit opt-in for phone/laptop file access. Neither listener sends an `Access-Control-Allow-Origin` header any more — the wildcard is gone. WiFi sync (3004) is untouched and still binds every interface; that stays open (docs-audit/issues/wifi-sync-bind-address.md).
- The agent API moves to port `46204`; the native macOS bridge keeps `46203`. Both used to default to `46203`, so whichever started second lost the bind and the error was swallowed. `aartiq-mcp` still targets `46203` — its BridgeClient calls only the native bridge's `/native-mac-ui/*` routes.
- New gate: `tests/network-listener-hardening.test.js` pins the loopback call sites, the env override, the missing CORS headers, and the port split. Mutation record: `docs-audit/mutation-check-network-hardening.txt`.
- `addAllowedDirectory` now refuses system roots — the filesystem root, the directories the operating system lives in, and Windows drive roots / system directories — and records the refusal in the audit trail instead of writing it to settings. This is exact-match: a path *under* a root is still allowed, so the boundary is visible and deliberate. Flagged for maintainer review (docs-audit issue M12). Gate: `tests/permission-store-system-root.test.js` (12 tests; 10 failed before the fix). Mutation record: `docs-audit/mutation-check-system-roots.txt`.

#### Remote-origin shell commands require approval (#23)
- `execute-shell-command` was registered with `requiresApproval: 'never'`, so a remote-origin call skipped the approval tickets and executed directly. It now registers explicit origin policies `{ local: 'never', remote: 'always' }`, the capability controller rejects any attempt to register it `never` for remote callers, and remote execution requires a single-use, input-hash-bound ticket redeemed over QR + PIN. `tests/remote-shell-approval.test.js` (9/9).

#### Default allowlist narrowed; sensitive paths denied unconditionally (#23)
- The default seeded `home`, `Desktop`, `Documents` and `Downloads` as read-write. It is now a single dedicated workspace (`~/.aartiq/sandbox-workspace`) plus `/tmp`, and `~/.ssh`, `~/.gnupg`, `~/.aws`, `~/.config/gcloud`, `~/.azure`, `~/.kube`, browser profiles, password managers, keychains, shell history and `.env` files are denied even when a parent directory is allowed — mirrored into the OS sandbox profiles (Seatbelt, bubblewrap, AppContainer).

#### Sync sessions use short-lived, device-bound tokens (#23)
- The permanent pairing token is no longer the wire credential: 15-minute access tokens with 7-day device-bound refresh tokens, `unpairDevice` revokes and disconnects immediately, every WebSocket sync action and PDF sync HTTP endpoint requires authentication, PDF sync validates `Host` (DNS rebinding), five failed pairing attempts trigger a 15-minute lockout, and new pairing or token refresh from a new network raises a security notification. `tests/sync-auth-tokens.test.js` (15/15).

#### Approval dialogs tell the truth; biometrics are real (#23)
- The buttons claimed "Approve with Touch ID" with no biometric API ever called and the `requireBiometric*` flags ignored. They are now honestly `['Deny', 'Approve']`, real verification is implemented (macOS LocalAuthentication, Windows Hello, Linux polkit/fprintd), and the flags are enforced fail-closed: unsupported or cancelled verification denies the action. `tests/native-approval-biometrics.test.js` (7/7).

### Agent tools and research verification

#### Single-page search and DOM control
- New Agent API tools: `page_find` (search one already-open page, no network request and no other tab touched), `dom_query`, `get_page_text`, `web_search`, `news_search`, `search_providers`.
- `page_find` defaults to `mode="tree"`, matching accessible name, value, href and role across the whole snapshot and returning refs that `click_ref` / `fill_ref` accept. Nodes nested inside structural wrappers are found, and actionable-only filtering does not hide them. `mode="text"` scans rendered prose and returns context snippets.
- `search_providers` reports which provider is configured, whether it scrapes, and whether it has a news index — so "why are these results undated" is answerable instead of mysterious.

#### Search prefers APIs and says so when it scrapes
- Tavily is the recommended single key (1,000 free credits/month, no card). SerpAPI (250/month) and Brave (card + attribution required) also work. Google Custom Search JSON is marked deprecated — closed to new customers, existing keys end 2027-01-01.
- With no key configured, search still runs by scraping a search engine's HTML. That path is rate-limited, slower, breaks without warning when the markup changes, and returns no publication dates. It is labelled as scraped wherever it is reported rather than presented as equivalent.

#### Form filling split from form submission
- `fill_form` (verb `input`) fills and never submits. `form_submit` (verb `sideEffecting`) goes through the approval gate. They are separate tools rather than one tool with a `submit` flag, so the side effect cannot be reached by passing a parameter.
- `autofill_match`, `vault_list` and `vault_unlock` join the Forms category.
- No field is written that the user did not specify, and a readOnly or disabled field is reported as not filled rather than counted as success.
- `fillFormScript` no longer falls back to `document.forms[0]`, so a fill cannot land in an arbitrary form, and it no longer submits.

#### Element refs fail loudly instead of addressing the wrong thing
- Refs bind by a `data-aartiq-ax` stamp the collector writes onto actionable nodes, with `backendNodeId` as first-priority identity. A stale ref now errors instead of scripting whatever element happens to occupy that position after the page shifts.
- The collector stamps only actionable elements. Blanket stamping perturbed page code that queries the DOM.
- `SnapshotManager` no longer prunes `depth` after recursing, which had been flattening the tree it returned.

#### Claim-level cross-verification, and last source only when dates are real
- New `src/lib/research-pipeline.ts` runs a bounded plan → search → fetch → extract → cross-verify → rank → generate job behind Deep Research, with the search provider, page fetcher and progress emitter injected so the whole pipeline tests without network access.
- Claims are keyed on `subject|verb`, so "450 million dollars" and "450 million euros" remain one claim with two conflicting figures instead of being matched into agreement.
- Corroboration requires ≥2 distinct domains, and domains are re-derived from each claim's URL rather than trusted from the caller — `news.reuters.com` and `uk.reuters.com` no longer pass as two independent sources.
- A last source is named only when publication timestamps are reliable. Otherwise the answer is "unknown" with the reason attached, so callers do not retry and guess.
- Search budget options are per-run with defaults; an absent option takes the default instead of clamping to a minimum.
- Progress streams to the chat sidebar over `research-progress`, and a "Sources disagree" panel renders unresolved contradictions inline.
- Known limit, stated rather than hidden: claim extraction surfaces numeric claims with a named subject, so disputed qualitative findings never reach the contradictions panel. A false negative rather than a false positive; the coverage figure reflects numeric agreement specifically.

#### Fixes found by the new tests
- `typeScript` emitted a bare `clearFirst` identifier, throwing `ReferenceError` on every `type_ref`.
- Contenteditable detection relied only on `el.isContentEditable`, so `fill_form` reported success on a plain div.
- The number regex required whitespace after a magnitude, so "raised 100 million." was read as `100` and turned agreement into a false contradiction.
- Subject extraction keyed on articles and pronouns merged every claim into `the|company`.
- Terminal pipeline status was keyed on pages attempted rather than pages read.

### Testing after the beta
- `tests/agent-api-bridge-tools.test.js` (35), `tests/page-scripts-forms.test.js` (48), `tests/snapshot-ref-binding.test.js` (24), `tests/web-search-service.test.js` (30), `tests/research-pipeline.test.js` (60), `tests/research-progress-plumbing.test.js` (24).
- B1 and B2 are mutation-recorded, not just tested: removing the atomic claim is killed by four tests, moving it below the await (the original bug shape) by three; the `consumedTickets.add` mutation **survived**, and the record says so instead of papering over it (#16).

## Version 0.3.7 — Windows AppContainer OS-Level Sandboxing

### Security

#### Windows OS-Level Sandboxing (AppContainer)
- The Windows sandbox upgraded from Job-Object containment to a full **AppContainer** (Windows 8+), matching the OS-enforced guarantees already provided by Seatbelt (macOS) and bubblewrap (Linux).
- The target runs under a **restricted token** (dangerous privileges DELETED, Low mandatory integrity label) created from the helper's own primary token, then launched as an **AppContainer** via the `SECURITY_CAPABILITIES` startup-info attribute list (the Microsoft LaunchAppContainer pattern). The OS builds the AppContainer token at creation time; the target never runs a single instruction uncontained.
- **Directory allowlist enforced by the OS**: the target's package SID is granted ACL access ONLY to the allowlisted directories, the sandbox workspace, and the resolved executable (via `icacls`). Anything not allowlisted stays DENIED. Grants are revoked and the AppContainer profile deleted after every run.
- **Network denied by the OS**: the AppContainer carries ZERO capabilities, so it cannot initiate network connections. High/critical-risk commands now get network isolation on Windows ("deny all" network policy).
- **Isolated temp state**: `TEMP`/`TMP`/`LOCALAPPDATA` are rerouted into the per-run AppContainer profile folder (`GetAppContainerFolderPath`).
- **Fail closed**: any step (profile creation, SID derivation, ACL grant, suspended start, job assignment verification) failing denies the command with `SANDBOX_SETUP_FAILED`; execution never falls back to an unsandboxed process.
- `isolation` results now report `{ filesystem: true, network: true, process: true }` on win32; results also carry `appContainer`, `restrictedToken`, and `integrityLevel` fields.

#### macOS Seatbelt Hardening
- The generated profile now **denies AF_UNIX sockets** (`(deny system-socket)`) in addition to the existing `(deny network*)` IP-socket block. Local IPC sockets (syslog, Docker, P2P services) are no longer reachable from the sandbox.
- **Signal confinement**: `(deny signal)` by default, re-allowed only for the sandbox's own processes (`(allow signal (target self))` and `(target children)`); a sandboxed command can no longer signal unrelated host processes.
- **Executable-mapping strictness**: `(deny file-map-executable)` with `(allow file-map-executable ...)` mirrors the existing process-exec allowlist.
- **mount/umount denied** (`(deny file-write-mount file-write-umount)`) so the file allowlist cannot be widened at runtime.
- These hardening rules are asserted in `tests/sandbox-security.test.js` and proven at runtime on macOS (AF_UNIX bind denied, cross-process signal denied, self-signal allowed).

#### Linux bubblewrap Hardening
- Sandbox namespaces expanded to **pid/net/ipc/uts/user/cgroup + a new session** (`--unshare-user`, `--unshare-cgroup`, `--new-session`), closing escape routes through cgroups, user namespaces, and controlling terminals.
- The capability pre-flight probe now exercises the same expanded flags, so environments where those namespaces cannot be created fail closed instead of degrading.

#### CI Platform Matrix
- `.github/workflows/jest.yml` now runs the sandbox suites on **all three platforms**: `windows-latest` (AppContainer runtime), `macos-latest` (Seatbelt runtime enforcement), and `ubuntu-latest` (bubblewrap; runtime blocks skip if the runner restricts user namespaces, while fail-closed contract tests always run).
- Windows AppContainer runtime invariants (suspended start, OS-enforced ACL allowlist, verified Job Object, grandchild containment, kill-on-close) execute on every push/PR on `windows-latest`.

### Files Changed (Key)

### Files Changed (Key)

| File | Change |
|------|--------|
| `src/core/win-job-runner.ps1` | Rewritten: AppContainer profile, package-SID ACL grants, `CreateProcessAsUser` + `SECURITY_CAPABILITIES` attribute list, restricted Low-IL token, job verified-assignment |
| `src/core/sandbox-executor.js` | `WIN_ISOLATION` now full; stages an AppContainer `sandbox` payload; empty `networkAllowlist` = enforced deny-all |
| `src/main/handlers/utils.js` | High/critical commands request "deny all network" on every platform incl. Windows |
| `tests/windows-job-sandbox.test.js` | AppContainer invariants + OS-allowlist runtime tests |
| `tests/sandbox-security.test.js` | Windows isolation contract updated |

### Overview
A major release focused on security hardening, DOM automation reliability, native OS verification, and AI skill management. Replaces PowerShell-based biometrics with native WebAuthn/FIDO2, introduces a directory allowlist for AI file access, upgrades the DOM engine to v2 with cascading fallbacks, and adds deep research with execution tracking.

### Security

#### Native WebAuthn/FIDO2 Verification
- **New `webauthn-service.js`**: Unified WebAuthn service wrapping `@beeper/webauthn-authenticator` (NAPI-RS bindings to `webauthn-authenticator-rs`)
- **Challenge-Response**: Each verification generates a 256-bit random nonce; the authenticator signs it with a TPM-backed private key
- **TPM-Backed Keys**: Private keys never leave the hardware security module — stored in TPM 2.0
- **Credential Storage**: WebAuthn credentials stored in `~/.aartiq/webauthn-credentials.json` (mode 0600)
- **No more PowerShell spawning**: Eliminated 1-3s PowerShell process overhead, temp `.ps1` files, and plaintext token storage
- Platform support: Windows 10 1903+ (webauthn.dll), macOS 12+ (caBLE via AuthenticationServices), Linux (password fallback)

#### Vault & Credential Security
- **Vault encryption key moved to native OS keychain** — no longer stored in plaintext config files
- **Vault migration** to Windows Job Object containment for process isolation

#### Directory Allowlist for AI File Access
- New allowlist system restricts which directories the AI can read/write via shell commands
- Prevents unauthorized file access outside user-approved paths

#### Security Patch
- Patched shell injection vulnerability, credential storage exposure, and Shift+Tab permission bypass

### AI & Automation

#### On-Demand Skill Loading
- AI loads skills dynamically based on task context instead of loading all at startup
- Action chain capabilities demo and settings management for skills
- SkillLoader rewritten in pure JS with correct require paths (`.ts` → `.js`) and validation allowlist fixes

#### Deep Research Pipeline
- Upgraded deep research with execution tracking UI
- Real-time progress visibility for multi-step research tasks

#### AI Provider Settings
- Configurable AI providers in settings UI
- Tagline gradient styling

### DOM Engine v2

#### Cascading Fallbacks
- `dom-fill-form` and `dom-multi-fill-form` upgraded to DOM engine v2
- Multi-strategy fallback chain for element interaction — tries CSS selector, text content, ARIA role, placeholder, and broad element scan
- `dom-click-element` hardened with default fallback strategies when no specific params match
- YouTube-specific selectors for subscribe button and other common interactive elements

#### Zoom Factor Guard
- Fixed `NaN` crash when `getZoomFactor()` returns before view is ready
- Guarded with `Number.isFinite()` check and try/catch

#### Test Suite
- 110 Jest tests for DOM engine v2, skill loading, and DOM handler cascading fallbacks

### Settings & UI

#### Dynamic Browser Controls
- Settings panel triggers for real-time browser control adjustments
- UI polish across settings panels

#### MSIX / Windows Fixes
- Fixed black taskbar icon background (cyan overlay) on Windows
- Job Object containment for Windows Store compliance

### Files Changed (Key)

| File | Change |
|------|--------|
| `src/lib/webauthn-service.js` | New: Unified WebAuthn/FIDO2 service |
| `src/lib/native-os-verifier.js` | Updated: WebAuthn primary, PowerShell fallback |
| `src/service/windows-hello-auth.js` | Rewritten: WebAuthn challenge-response |
| `src/service/biometric-auth.js` | Updated: WebAuthn for Windows |
| `src/main/handlers/browser-handlers.js` | DOM click fallback strategies, zoom guard |
| `main.js` | DOM click fallbacks, zoom guard, skill loading |
| `src/components/AIChatSidebar.tsx` | FIND_AND_CLICK / CLICK_ELEMENT param fallbacks |
| `src/lib/skill-loader.js` | On-demand skill loading |
| `src/service/permission-api.js` | Directory allowlist, permission gating |
| `package.json` | Added `@beeper/webauthn-authenticator` |

### Dependencies Added
- `@beeper/webauthn-authenticator` — NAPI-RS bindings for WebAuthn/FIDO2 authenticator operations

---

## Version 0.3.3 - Claude Desktop MCP Server (2026-07-13)

### Overview
Complete rewrite of the Claude Desktop MCP server from 21 standalone tools to 64 integrated tools. Claude Desktop now has full control over a running Aartiq browser — AI chat with RAG/web search/PDF generation, bookmarks, history, settings, scheduling, permissions, security, and panel management.

### Changes

#### Claude Desktop MCP Server (64 Tools)
- **Architecture rewrite**: MCP server runs as Node.js stdio process → HTTP bridge (port 46203) → running Aartiq browser
- **No standalone mode**: All tools require the browser to be running, so Claude gets the full AI pipeline (RAG, web search, PDF, navigation, structured output) instead of dumb standalone commands
- **AI sidebar integration**: `send_ai_prompt` goes through the actual sidebar component, not the simplified `/cli/ask` endpoint
- **8 tool categories**: AI Chat (8), Tabs (8), Page Interaction (2), Bookmarks & History (5), Document & Media (3), Settings (8), Scheduling (6), Permissions & Security (8), System (5), Panels (9), App Knowledge (3)

#### New Bridge Endpoints (main.js)
- Sidebar control: `GET /sidebar-state`, `POST /sidebar/open|close|toggle`
- Bookmarks: `GET /bookmarks`, `POST /bookmarks/add|remove`
- History: `GET /history`, `POST /history/clear`
- Settings: `GET /settings`, `POST /settings/update`
- Permissions: `GET /permissions`, `POST /permissions/grant|revoke`
- Automation: `GET /automation/tasks`, `POST /automation/tasks/create|toggle|delete|run`
- App info: `GET /app-info`

#### Prompt Handler Fix
- Fixed `native-mac-ui-submit-prompt` handler to wait 5s for the renderer sidebar to pick up the prompt before falling back to the dumb AiGateway path
- Ensures full-power AI pipeline runs when sidebar is mounted

#### Files
- `aartiq-mcp/server/index.js` — Rewritten: 64 tools
- `aartiq-mcp/server/bridge-client.js` — New: HTTP bridge client with prompt-wait logic
- `aartiq-browser/main.js` — Added bridge endpoints + prompt handler fix
- `aartiq-mcp/manifest.json` — Updated to v2.0.0
- `aartiq-mcp/package.json` — Updated to v2.0.0

---

## Version 0.3.0 - Microsoft Store & Security Hardening (2026-07-07)

### Overview
Major milestone: Aartiq is now available on the Microsoft Store. This release hardens SecureDOMParser with base64 payload decoding, fixes security severity inconsistencies, and overhauls the Windows title bar for a native experience.

### Changes

#### Microsoft Store
- **Store Listing**: Aartiq is now published on the Microsoft Store — direct install link added across all READMEs.
- **MSIX Pipeline**: Automated Windows MSIX build workflow with identity injection for Store submission.
- **Code Signing**: Self-signed certificate generation for MSIX sideloading, upload dev-cert.cer for enterprise deployment.
- **Windows Compliance**: MSIX MinVersion set to 10.0.17763.0 per Store requirements.
- **Transparent Logo**: Icon switched to logo-transparent.png for clean MSIX/AppX packaging across Windows and Linux.

#### Security Hardening
- **Base64 Payload Decoding**: `SecureDOMParser.analyze()` now extracts and decodes base64 strings from content, then re-scans the decoded output against all injection patterns. Previously, only encoding *function calls* were detected — raw base64 strings containing shell commands would pass through. (Fixes the "decoding obfuscated payloads" gap.)
- **Consistent Shell Severity**: `getSeverity()` now returns `'critical'` for *all* shellPrimitives matches — `dd if=`, `mkfs`, `shutdown`, `format C:`, `halt`, `systemctl stop`, etc. Previously these fell through to `'info'` and were never redacted from sanitized content.
- **Credential URL Regex Fix**: The `apiKeyPatterns` entry now requires a URL scheme prefix (`https://`, `ftp://`, etc.) — previously it matched ordinary text like `foo:bar@baz`, causing false-positive over-redaction.
- **Privacy Policy**: Added privacy policy with contact info for Store submission.

#### Windows Title Bar Redesign
- Replaced macOS-style traffic light buttons with standard minimize/maximize/close layout on non-Mac platforms.
- Window buttons now render inline in TitleBar, WelcomeScreen, and StartupSetupUI.
- Hover/active states, spacing, and sizing tuned for native feel.

#### Fixes
- Fixed BrowserView not preserving cookies/auth across restarts (fixed persistent partition).
- Fixed settings page crash.
- Fixed navigation success detection for redirect-heavy pages; added retry logic for JS-heavy page extraction.
- Fixed deepseek-r1 model defaults not removable by user.
- Fixed WelcomeScreen broken IPC icon load — uses /logo-transparent.png directly.
- Fixed 16x16 icon replaced with 256x256 for Windows builder.
- Fixed artifact upload directory flattening for CI release.
- Fixed app:registerAppFileProtocol() not being called.
- Fixed OCR/robot service initialization; added DOM/OCR preference toggle.
- Fixed macOS app launch issues with ad-hoc signing.

#### Technical
- Enhanced store/selectors for better state management.
- Refactored web search service.
- Updated browser/file handlers.
- Enhanced UI components (StartupSetupUI, WelcomeScreen, TitleBar, VirtualizedTabBar).
- Updated READMEs with Microsoft Store links and website URL.
- Setup UI now displays correctly on first run (onboarding flow).

---

## Version 0.2.96 - Nexus-AI Bridge & Native Panels Update (2026-06-17)

### Overview
Added the Nexus Bridge API server (port 9922) for full browser automation from Nexus-AI. Updated native macOS panels with improved stability.

### Changes

#### Nexus Bridge API (Port 9922)
- **New HTTP Server**: Express server on port 9922 with 15 endpoints for Nexus-AI integration.
- **Browser Automation**: `GET /api/tabs`, `POST /api/create-tab`, `POST /api/close-tab`, `POST /api/navigate-tab`.
- **JavaScript Execution**: `POST /api/execute-script` for running arbitrary JS in the active tab.
- **Page Capture**: `GET /api/capture-page` (full HTML), `GET /api/extract-content` (plain text).
- **UI Automation**: `POST /api/find-and-click`, `POST /api/type-text`, `GET /api/get-selected-text`.
- **Navigation**: `POST /api/go-back`, `POST /api/go-forward`, `POST /api/reload`.
- **Auth Sync**: `POST /api/auth-sync` shares authentication state with Nexus-AI.
- **Configurable Port**: Set via `NEXUS_BRIDGE_PORT` env var (default: 9922).

#### Native Panels
- Updated NativePanels binaries (clipboard, downloads, permissions, menu, settings, sidebar, action-chain, apple-ai).

#### Technical
- CLI auto-installer now uses `execSync` for macOS symlink creation.
- CloudSync service reliability improvements.
- BrowserViewContainer UI fixes.

---

## Version 0.2.9.4 - Terminal Control & AI Reliability (2026-04-23)

### Overview
Introduces the Aartiq CLI for terminal-based control and hardens AI automation with auto-continuation and finalized Siri integration.

### Changes

#### Aartiq CLI
- **New CLI Tool**: `scripts/aartiq-cli.js` allows controlling the browser via terminal.
- **Commands**: `aartiq ask`, `aartiq search`, `comet screenshot`.
- **Authentication**: Secure token-based auth via `~/.aartiq-token`.
- **Global Access**: Registered as `comet` binary in `package.json`.

#### AI Reliability & Automation
- **Auto-Continuation**: Implemented "Keep-Alive" loop in `AIChatSidebar.tsx` to handle truncated AI responses.
- **Siri & Shortcuts**: Finalized zero-setup `AppIntents` for macOS Shortcuts/Siri.
- **Deep Link Sync**: Unified routing for `aartiq://` across CLI and Siri.

#### Technical
- Added CLI endpoints to native bridge server in `main.js`.
- Captured `finishReason` in LLM streams for better continuation logic.
- Updated root `README.md` and `AI-GUIDE.md` with new standards.

---

## Version 0.2.10 - Code Refactoring (2026-04-17)

### Overview
Major refactoring to split large files into smaller, more maintainable modules.

### Changes

#### main.js Refactoring
- Extracted shell command execution to `src/core/shell-executor.js`
- Extracted system controls (volume, brightness) to `src/core/system-controls.js`
- Extracted command validation to `src/core/command-validator.js`
- Extracted PDF generation helpers to `src/core/pdf-generator.js`
- Extracted vault handlers to `src/core/vault-handlers.js`
- Extracted Gmail handlers to `src/core/gmail-handlers.js`
- Extracted IPC handlers to `src/core/ipc-handlers.js`
- Added unified `src/core/index.js` module exports

#### TypeScript Fixes
- Excluded broken Thuki components from tsconfig
- `npx tsc --noEmit` now passes with 0 errors

#### Cleanup
- Removed duplicate `release_notes/CHANGELOG.md`
- Updated README.md

---

## Version 0.2.7.1 - TypeScript Compilation Fixes (2026-04-06)

### Overview
Patch release addressing TypeScript compilation errors and type safety improvements.

### Changes

#### TypeScript Fixes
- **Security.ts**: Fixed regex pattern type casting with explicit `RegExp[]` casting
- **electron.d.ts**: Added complete plugins API interface (12 methods + 3 event listeners)
- **PluginSettings.tsx**: Added proper type mapping and callback annotations
- **AIChatSidebar.tsx**: Fixed `result.output` → `result.result`
- **AIUtils.ts**: Fixed `data.title` → `title` in buildCleanPDFContent

#### Build System
- Replaced ES2018 `gs` regex flags with compatible `[\s\S]*?` pattern
- Updated tsconfig.json target from ES2017 to ES2020

### Verification
- `npx tsc --noEmit` passes with 0 errors
- `npm run predev` compiles successfully

---

## Version 0.2.4-stable - PDF & OCR Improvements (Current)

### Overview
Comet v0.2.4-stable introduces major improvements to PDF generation, OCR/screenshot functionality, and bug fixes for duplicate commands.

### March 26, 2026 - Update Details

#### New Features

1. **Enhanced PDF Generation with JSON Support**
   - AI can now generate structured JSON-based PDFs with multi-page support
   - New `buildEnhancedPDFFromJSON` function for JSON-to-PDF conversion
   - Added `generateSmartPDF` with automatic fallback (JSON → markdown)
   - Page detail levels: brief, standard, detailed - AI controls content density per page
   - Icon library with 70+ emoji icons for PDF sections
   - Table of Contents auto-generation for multi-page PDFs

2. **Screenshot & OCR Improvements**
   - Fixed `SCREENSHOT_AND_ANALYZE` command with proper error handling
   - Now uses `captureBrowserViewScreenshot` for accurate browser content capture
   - Added Tesseract.js OCR on captured images
   - Fallback chain: Browser screenshot → Tesseract OCR → Vision AI → Basic OCR
   - ScreenVisionService now has Claude-to-Gemini fallback

3. **Error-Proof Browser**
   - Added `did-fail-load`, `render-process-gone`, `unresponsive` handlers for BrowserView
   - Navigation retry logic (2 attempts before fallback error page)
   - SSL certificate handling - allows dev certificates, logs warnings
   - Global uncaught exception handlers in main process
   - Non-critical error filtering (Criteo, GPU warnings)

4. **Download Panel Fixes**
   - Fixed duplicate file entries showing in downloads panel
   - Proper useEffect cleanup for download event listeners
   - Added "Click to Open" functionality for completed downloads
   - Downloads now store full file path for opening

#### Bug Fixes

1. **Command Parsing - No More Duplicates**
   - Root cause: Two separate parsers (AICommandParser + AICommandOutput) extracting same commands
   - Added deduplication in `parseAICommands` using `Set<string>` tracking `type:value`
   - HTML comment format now supported in main parser: `<!-- AI_COMMANDS_START -->`
   - Removed redundant `parseCommandsFromAIOutput` call in AIChatSidebar

2. **PDF Generation - No More Duplicates**
   - Fixed duplicate PDF generation by deduplicating commands before execution

3. **CSS Fixes for PDF**
   - Removed rounded corners from tables, code blocks, images
   - Changed `overflow: hidden` to `overflow: visible` to prevent text hiding
   - Added `table-layout: fixed` for proper table rendering

#### Technical Changes
- Added new types: `PDFDetailLevel`, `PDFPage`, `PDFSection`, `EnhancedPDFData`
- Added `PDF_ICONS` constant with 70+ icon mappings
- Added `getIcon()` function for icon resolution
- Added `open-file` IPC handler for opening downloaded files
- Updated download events to include file path: `{ name, path }`

---

## Version 0.2.5 - Shell Command Auto-Execution

### Overview
Comet v0.2.5 introduces fully automatic shell command execution with zero permission dialogs. Shell commands now run directly without blocking popups.

### March 24, 2026 - Update Details

#### New Features

1. **Auto-Executing Shell Commands**
   - All shell commands now execute automatically without any permission dialogs
   - Removed the blocking permission dialog that appeared for every command
   - Commands go directly to execution after validation

2. **New Permission Settings Panel**
   - Added dedicated "Permissions" section in Settings (Settings > Permissions)
   - Lists macOS system permissions: Screen Recording, Accessibility, Automation
   - "Open Settings" buttons to quickly access System Preferences
   - Shell command status and auto-approval information

3. **Improved JSON Command Parsing**
   - Fixed regex pattern for `{"commands": [...]}` format
   - JSON commands now parse correctly from AI responses
   - Supports both legacy tag format and new JSON format

4. **Updated AI Instructions**
   - AI now knows permissions are handled automatically
   - Removed "requires permission" text from SHELL_COMMAND docs
   - AI no longer asks user for permission - commands execute directly

#### Technical Changes
- `checkShellPermission()` now returns `true` for ALL commands (no dialogs)
- Removed dialog.showMessageBox call from permission check
- Added PermissionSettings component in Settings panel
- Added IPC handler `open-system-settings` for opening macOS Preferences
- Updated preload.js with openSystemSettings API

#### Removed
- Permission dialog from shell command execution
- Blocking "macOS Permissions Required" dialog that appeared on every command

---

## Version 0.2.5 - Shell Command Improvements (Earlier)

### Overview
Comet v0.2.5 introduces major improvements to shell command permissions and the "Always Allow" functionality.

### Removed Features
- **ORGANIZE_FOLDER command**: Removed native folder organization command
- AI now uses shell commands (ls, mkdir, mv) to organize folders instead

### New Features

#### 1. Smart Shell Permission Dialog
- **AI-powered command explanations**: Each shell command now shows what it does
- **Safety level indicator**: Shows safe/medium/high/critical risk levels
- **Command analysis**: Automatic detection of potential harms

#### 2. Safe Commands Whitelist
- Commands like `ls`, `cp`, `mv`, `cat`, `mkdir`, `touch`, `find`, `grep`, `tar`, `git`, `npm`, `node`, `python`, `curl`, `wget`, `open` are recognized as safe
- After first approval, these commands are permanently allowed (no repeated prompts)
- Stored in permission store across sessions

#### 3. Permanent "Always Allow"
- Fixed the session-only bug: "Always Allow" now persists across browser restarts
- Permissions stored in `comet-permissions.json` in user data folder
- No more re-approving same commands after restart

#### 4. Shift+Tab Quick Allow
- **Fixed**: Shift+Tab now works for ALL risk levels (including high-risk)
- Press Shift+Tab to instantly approve any permission dialog
- Visual glow feedback when activated

#### 5. Folder Organization via Shell
- When user asks to organize a folder, AI now:
  1. Runs `ls <folder>` to see contents
  2. Runs `mkdir -p` to create category folders (Images, Documents, Videos, etc.)
  3. Runs `mv` to move files into appropriate folders
- All commands go through normal permission flow

### Technical Changes
- `checkShellPermission()` now checks permission store at start
- `execute-shell-command` IPC accepts `preApproved` flag to skip duplicate dialogs
- Added SAFE_COMMANDS whitelist in main.js
- Added `explainCommand()` function for AI-generated explanations
- Added `analyzeCommandRisk()` function for risk assessment

### Bug Fixes
- Fixed "Always Allow" not working (was using session-only flag incorrectly)
- Fixed Shift+Tab not working for high-risk commands
- Fixed double permission dialogs for shell commands

---

## Version 0.2.4 - JSON Command Update

### 🎯 Overview
Comet v0.2.4 introduces a comprehensive restructuring of command parsing with dedicated JSON formats, separating PDF generation, action tags, and shell commands from main chat while maintaining full integration in export logs.

### 📦 New Command Parsers

#### 1. PDF Command Parser (`PDFCommandParser.ts`)
- **Dedicated JSON format** for PDF generation commands
- Support for extended options: title, subtitle, author, filename, screenshot, attachments, liveData
- Automatic live data detection for news/reports
- PDF command validation and sanitization
- Export format for PDF logs

#### 2. Action Tag Parser (`ActionTagParser.ts`)
- **Structured JSON format** for all action tags
- Category classification: navigation, browser, system, media, automation, utility, gmail, meta
- Permission level tracking: low, medium, high
- Confidence scoring for command parsing
- Value extraction with pipe-separated options support

#### 3. Shell Command Parser (`ShellCommandParser.ts`)
- **Robust shell command validation** with comprehensive security checks
- Dangerous pattern detection: recursive deletes, fork bombs, disk writes, shutdown commands
- Risk level assessment: low, medium, high, critical
- Blocked commands list with safe alternatives
- Platform-specific command transformations
- Sanitization and timeout management

### 🏪 Action Logs Store (`ActionLogsStore.ts`)
- **Separate log management** for PDF, actions, shell, OCR, and DOM
- Persistent storage to localStorage
- JSON and text export formats
- Summary statistics for each log type

### 🔧 Unified Command Parser (`AICommandParser.ts`)
- **Integrated parser** combining all command types
- Unified parsing result with metadata
- Legacy support for backward compatibility
- Export formatting with JSON structure
- Category and risk metadata

### 🎨 UI/UX Improvements

#### Action Chain Queue
- JSON format display for commands
- Category icons and color coding
- Permission status indicators
- Risk level badges for shell commands

#### Export Functionality
- Separate JSON sections for PDF, actions, and shell logs
- Structured export format for all command types
- Full action chain traceability

#### Collapsible Chat Elements
- OCR results in collapsible panels
- DOM extraction results with filter statistics
- Visual distinction between result types

### 📋 Supported Commands (v0.2.4)

#### Navigation Commands
- `[NAVIGATE: url]` - Navigate to URL
- `[OPEN_VIEW: view_name]` - Switch workspace view
- `[RELOAD]` / `[GO_BACK]` / `[GO_FORWARD]` - Browser navigation

#### Browser Commands
- `[SEARCH: query]` - Default engine search
- `[WEB_SEARCH: query]` - Real-time web search with RAG
- `[READ_PAGE_CONTENT]` - Read active tab content
- `[LIST_OPEN_TABS]` - List all open tabs
- `[DOM_SEARCH: query]` - Search page DOM
- `[DOM_READ_FILTERED: query]` - Read DOM with filtering

#### Automation Commands
- `[CLICK_ELEMENT: selector | reason]` - Click by CSS selector
- `[FIND_AND_CLICK: text | reason]` - Find and click text
- `[FILL_FORM: selector | value]` - Fill form field
- `[SCROLL_TO: selector]` - Scroll to element

#### Media Commands
- `[SCREENSHOT_AND_ANALYZE]` - Capture and analyze screen
- `[OCR_SCREEN]` / `[OCR_COORDINATES: x,y,w,h]` - OCR extraction
- `[SHOW_IMAGE: url | caption]` - Display image
- `[SHOW_VIDEO: url | title | description]` - Display video card

#### System Commands
- `[SHELL_COMMAND: command]` - Execute terminal command
- `[SET_VOLUME: percentage]` - Set system volume
- `[SET_BRIGHTNESS: percentage]` - Set screen brightness
- `[OPEN_APP: app_name]` - Launch application
- `[SET_THEME: dark|light|system]` - Change theme

#### Utility Commands
- `[GENERATE_PDF: title | options...]` - Create branded PDF
- `[GENERATE_DIAGRAM: mermaid_code]` - Create Mermaid diagram
- `[OPEN_PDF: file_path]` - Open PDF in viewer
- `[ORGANIZE_FOLDER: path]` - Organize folder by type
- `[WAIT: milliseconds]` - Pause execution

#### Gmail Commands
- `[GMAIL_AUTHORIZE]` - Authorize Gmail access
- `[GMAIL_LIST_MESSAGES: query | max]` - List messages
- `[GMAIL_GET_MESSAGE: id]` - Get message content
- `[GMAIL_SEND_MESSAGE: to|subject|body]` - Send email
- `[GMAIL_ADD_LABEL: id|label]` - Add label

#### Meta Commands
- `[THINK: reasoning]` - Show AI reasoning
- `[PLAN: description]` - Show AI plan
- `[EXPLAIN_CAPABILITIES]` - List all capabilities
- `[OPEN_MCP_SETTINGS]` - Open MCP settings

### 📁 File Structure (v0.2.4)

```
src/lib/
├── AICommandParser.ts      # Unified parser (enhanced)
├── PDFCommandParser.ts     # NEW: PDF command parser
├── ActionTagParser.ts      # NEW: Action tag parser
├── ShellCommandParser.ts   # NEW: Shell command parser
└── ActionLogsStore.ts      # NEW: Action logs store
```

### 🔒 Security Improvements

#### Shell Command Protection
- 20+ dangerous pattern signatures
- Fork bomb detection
- Recursive delete prevention
- Privilege escalation blocking
- Network shell pattern detection
- Encoded command detection

#### Command Validation
- Length limits (1000 chars max)
- Blocked command list
- Safe alternative suggestions
- Sanitization of special characters

### 📊 Export Format (v0.2.4)

#### PDF Commands Export
\`\`\`json
{
  "type": "PDF_COMMANDS_EXPORT",
  "version": "1.0",
  "commands": [...]
}
\`\`\`

#### Action Tags Export
\`\`\`json
{
  "type": "ACTION_TAGS_EXPORT",
  "version": "1.0",
  "summary": { "total": 5, "byCategory": {...} },
  "commands": [...]
}
\`\`\`

#### Shell Commands Export
\`\`\`json
{
  "type": "SHELL_COMMANDS_EXPORT",
  "version": "1.0",
  "summary": { "riskLevels": {...} },
  "commands": [...]
}
\`\`\`

### 🐛 Bug Fixes

- Fixed duplicate command parsing in switch statements
- Fixed OCR result display in collapsible panels
- Fixed DOM extraction statistics display
- Fixed PDF screenshot capture timing
- Fixed shell command permission prompts

### 🚀 Performance

- Optimized command parsing with single-pass algorithms
- Reduced memory footprint for log storage
- Improved regex patterns for faster matching
- Lazy loading of parser modules

---

## Version 0.2.3 - Neural Action Queue

### 🎯 Overview
Enhanced AI reliability with the Neural Action Queue for autonomous web interaction.

### Changes
- Neural Action Queue for sequential command execution
- Full MCP integration for external data fetching
- Command chain visualization
- Improved permission handling

---

## Version 0.2.2 - Intelligence Update

### Changes
- Universal Neural Translation
- Neural Analysis Sidebar
- Find & Click (OCR)
- Persistent Neural Memory
- Google OAuth Integration

---

## Version 0.1.9 - Browser Enhancements & Bug Fixes

### 🔧 Major Fixes

#### 1. **Google Login Removed**
- Removed Google OAuth integration from main process (`main.js`)
- Updated authentication to use landing page web-auth flow
- Renamed `googleToken` → `authToken` for generic auth handling
- Updated UI to show "Authorize Workspace" instead of "Authorize via Google"
- Removed `google-oauth-login` IPC handler

#### 2. **Persistent LLM Cache Implemented**
- Added persistent cache storage to `llm_cache.json` in user data directory
- Cache survives app restarts, saving tokens and improving response times
- Automatic cache loading on startup
- Cache persists after each LLM generation

#### 3. **Enhanced External App Opening (Windows)**
- Improved `open-external-app` handler for Windows
- Now uses `start ""` command for better app discovery
- Supports both absolute paths and app names in PATH
- Fallback mechanisms for macOS and Linux

#### 4. **Screen Capture Handler Consolidation**
- Removed duplicate `capture-screen-region` handlers
- Consolidated to single implementation using `captureScreenRegion` helper
- Cleaner error handling and logging

#### 5. **Tesseract.js Initialization Fix**
- Fixed "Cannot read properties of null (reading 'host')" error
- Added explicit CDN paths for worker, language data, and core WASM
- Improved error logging for Tesseract initialization failures
- Uses jsdelivr and tessdata CDNs for reliable loading

#### 6. **Enhanced Calculator Functionality**
- Supports advanced math operations: `^` (power), `%`, bitwise operators
- Supports Math functions: `Math.sin()`, `Math.sqrt()`, `Math.PI`, etc.
- Safer evaluation using `new Function()` instead of `eval()`
- Better validation for mathematical expressions

#### 7. **Parallel AI Command Execution**
- AI can now execute multiple non-sequential commands simultaneously
- Sequential commands (navigation, form filling, clicks) run in order
- Parallel commands (volume, brightness, app opening) run immediately
- Improved command queue processing with better error handling

### 🎨 UI/UX Improvements

- Updated Settings Panel to use generic "Authorize Workspace" button
- Removed Google branding from authentication flows
- Improved login prompt messaging
- Better error messages for auth failures

### 🔒 Security Enhancements

- Shell command permission system remains in place
- User authorization required for new shell commands
- Improved command validation and sanitization

### 📝 Code Quality

- Removed dangling code from screen capture refactoring
- Fixed TypeScript lint errors for renamed auth properties
- Improved code organization in main process
- Better separation of concerns for auth handling

### 🐛 Bug Fixes

- Fixed profile photo visibility issues
- Resolved app path resolution on Windows
- Fixed cache persistence across sessions
- Corrected IPC handler naming conflicts

### 🚀 Performance

- LLM cache reduces redundant API calls
- Parallel command execution improves AI responsiveness
- Optimized screen capture workflow

### 🔐 Code Signing Setup

- **Windows**: Added code signing configuration for electron-builder
  - Supports `.pfx` certificates from trusted CAs
  - Automatic signing of executables and DLLs
  - GitHub Actions integration with secrets
  - See `CODE_SIGNING.md` for complete setup guide

- **Configuration Added**:
  - Certificate file path: `certs/aartiq-browser.pfx`
  - SHA256 signing algorithm
  - RFC3161 timestamping for long-term validity
  - Environment variable support (`CSC_LINK`, `CSC_KEY_PASSWORD`)

- **GitHub Secrets Required**:
  - `WINDOWS_CERTIFICATE`: Base64-encoded PFX file
  - `WINDOWS_CERTIFICATE_PASSWORD`: Certificate password

**Note**: Code signing certificate must be purchased separately (~$100-$400/year). See `CODE_SIGNING.md` for provider recommendations and setup instructions.

### 🐛 Crash Fix: Duplicate IPC Handler

**Issue**: "Attempted to register a second handler for 'capture-screen-region'"

**Cause**: Multiple app instances or hot reload during development

**Solutions**:
1. Close all app instances and restart
2. Kill lingering processes in Task Manager
3. Clear app cache if issue persists
4. Use `npm run check-dups` to verify no duplicate handlers

See `CRASH_FIX.md` for detailed troubleshooting guide.

---

## MCP Integration & AI Agency (Current)

### 🔗 Model Context Protocol (MCP) Support
- **Full MCP Integration**: Connect external Model Context Protocol (MCP) servers to gain new tools and access remote data.
- **Preset Servers**: Out-of-the-box support for GitHub, Google Drive, Dropbox, and more.
- **Centralized MCP Panel**: New dedicated settings section to manage all connected servers.
- **"Refresh All" Functionality**: One-click tool list synchronization for all active servers.
- **Dynamic Tool Discovery**: Automatic detection and display of available tools for each server.

### 🤖 AI Agency Improvements
- **New AI Command**: Added `[OPEN_MCP_SETTINGS]` to allow the AI to programmatically open the integration panel.
- **Permission-Gated Execution**: AI can only execute MCP tools from servers authorized by the user.
- **Smart Integration Prompts**: AI now recognizes when to ask for a new server connection to fulfill a user request.
- **Refined System Instructions**: Enhanced AI's understanding of external file fetching and repository access.

### 🎨 UI/UX Enhancements
- **Deep-Linked Settings**: Programmatic navigation to specific settings sections (e.g., straight to MCP).
- **Responsive Server Cards**: Premium UI for managing server status, tools, and connections.
- **Improved Information Hierarchy**: Better visibility for active tools and server states.

---

## Migration Notes

### For Developers

1. **Auth Token Changes**: If you're using `googleToken` in your code, update to `authToken`
2. **Client ID**: `googleClientId` → `clientId`, `googleRedirectUri` → `redirectUri`
3. **Login Handlers**: `handleGoogleLogin` → `handleLogin`, `handleGoogleSignOut` → `handleSignOut`

### For Users

- Authentication now goes through the landing page exclusively
- Existing sessions should continue working
- Cache will start building automatically on first use

---

## Known Issues

- `.exe` signing still pending (shows "unknown developer" warning)
- `robotjs` availability varies by platform (affects "Find & Click")
- Some Tesseract initialization may still fail on slow connections

## Next Steps

1. Implement code signing for Windows executables
2. Add alternative to `robotjs` for cross-platform click simulation
3. Implement offline Tesseract language data bundling
4. Add more comprehensive error recovery for AI commands
5. Implement request queuing for rate-limited APIs
