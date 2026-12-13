# A local service with an account of its own

## Signing the person's session in through a polkit helper

First establish whether the daemon can issue the credentials the whole window needs.
Test the case of a second account on a machine where someone already changed the service password.
A helper can authorize a local person through polkit, but the daemon must also have a supported way to recognize that authorization.

1. Trace each client separately, including the embedded web page and the tray.
   Compare the router's actual middleware for every method with the release's API description.
   Include session renewal, token creation and revocation, password changes, and what remains valid after each.
   If a fresh account needs an unknown password, stop at the design review.
   Preserve the existing password, other people's sessions and the token store.
2. For a daemon with a supported local sign-in, give the helper [one privileged operation](privileged-entry-points.md).
   With system D-Bus, use the unique sender of the incoming call as the polkit subject and obtain the UID from the bus.
   Never take a UID, session, destination, path, command or permission level from the request.
   Let polkit determine session activity and locality.
   Where the action allows an active local session, use `allow_active=yes` and require administrator authorization for both inactive and other subjects.
   Reject a vanished caller or an authorization error.
3. Authenticate the daemon before sending a credential.
   A loopback address alone does not identify the service.
   Use the daemon's supported private channel or verified transport with a fixed destination, no proxy or redirects, bounded responses and explicit timeouts.
   Have the daemon serialize first-use initialization with changes to the password.
   Distinguish an absent file from an unreadable one.
4. Return credentials only to the authorized caller, for example through a private socket pair with one end transferred in the directed D-Bus reply.
   Bind the result to the original connection and discard it on a switch.
   Keep secrets out of arguments, environment, units, URLs, diagnostics, tracing and the journal.
   Check storage protection from the first write, including temporary files, cookies and replacements.
   Show a precise localized failure with a next step if any part fails.
5. In an isolated session, reproduce the old prompt and then check actual page content, a session-only operation and the tray independently.
   Cover a missing helper, stopped or unexpected daemon, denied caller, malformed reply, wrong or revoked token, expired cookie with a valid token, second UID, restart, reinstall and upgrade.
   Verify the default is refused, an existing remote password still works, remote connections never receive local credentials, and a different UID cannot read the result.
   Use throwaway values and check for leaks without printing them.

## Traps found by reading CoolerControl 5.1.2

The initial 5.1.2 audit established these constraints before integration.

- The tray can connect while the page still asks for a password.
  A bearer token works for health checks, but the page verifies an administrator session cookie.
  Require a daemon-supported session grant before relying on the tray token.
  I followed [the Qt requests](https://gitlab.com/coolercontrol/coolercontrol/-/blob/5.1.2/coolercontrol/main_window.cpp) and [the page's login](https://gitlab.com/coolercontrol/coolercontrol/-/blob/5.1.2/coolercontrol-ui/src/stores/DeviceStore.ts) to [the router](https://gitlab.com/coolercontrol/coolercontrol/-/blob/5.1.2/coolercontrold/daemon/src/api/router.rs).
- A new account cannot provision itself after a password change.
  Creating a token requires the session, signing in requires the current password, and the daemon keeps a verifier.
  Even an authenticated password change checks the current password.
  Design the local authorization path with the daemon first, including how someone sets the first remote password.
  Never reset a person's password to complete local sign-in.
  I compared [session checks](https://gitlab.com/coolercontrol/coolercontrol/-/blob/5.1.2/coolercontrold/daemon/src/api/auth.rs) with [password storage](https://gitlab.com/coolercontrol/coolercontrol/-/blob/5.1.2/coolercontrold/daemon/src/auth/admin.rs).
  The separate grant function in the authentication module is compiled only for tests.

## Separate everyday controls from administration

List the method, matched route, current middleware, proposed privilege, reason and source line for each operation on the exact release being packaged.
Follow handlers through to their effects, including writes triggered later by persisted settings.
Retest that inventory when the upstream version changes.
Keep password changes, issuing other credentials, plugin controls, root file choices, service stops and hazardous hardware changes behind their own administrator action.
Check for privileged requests made automatically when the window opens.
A prompt for a background refresh defeats a sign-in designed to ask nothing.
Test denials through the daemon directly, even when the window hides a control.

- Reusing the desktop's write token gives an ordinary local session more power than the hardware controls need.
  In [5.2.0's router](https://gitlab.com/coolercontrol/coolercontrol/-/blob/5.2.0/coolercontrold/daemon/src/api/router.rs), stress tests are write operations. Alert changes can schedule a shutdown and a file sensor can name a path for the root daemon to open.
  Scope local access independently of the existing bearer tiers. Check typed payloads where one route serves both computed and file-backed sensors.
  I compared all 128 REST operations with 5.1.2 and followed the handlers into the alert controller and sensor repository.
- An upgrade test starts with no desktop token even though a password was set.
  Provisioning is a separate step in the Qt client. A password set by an HTTP script alone misses that step.
  Start the old window with a fresh home, enter a throwaway value through the form, then wait for the window to provision its token. Check the key's presence without displaying its value. Check file modes and attempt a read as a second UID before upgrading.
  I ran the packaged 5.1.2 window and daemon on an isolated display and checked the settings file and both daemon credential files after the dialog closed.

## A root socket and a desktop window

A service can issue a local credential even when its web interface knows only password sessions.
Keep the issuer on a Unix socket below a daemon-owned runtime directory with mode 0700 and check the peer UID at each end.
The root helper can expose the same parameterless method on two fixed system bus paths, each mapped to exactly one polkit action.
Resolve the unique sender before authorization and check it again after the decision.
Require an existing grant for that same subject before elevating it.
Rotate the ticket on elevation so a copy of the old ticket cannot gain authority.
Bound the lifetime and number of live grants.

Use a new socket pair for each reply.
Write one bounded packet, close the writing end and transfer only the reading descriptor in the directed reply.
Never hand the window the privileged socket.
Reject truncation, extra bytes, unexpected fields, a wrong service fingerprint or a changed destination.
Keep the ticket in the native window, out of JavaScript, and bind both network clients to the verified HTTPS origin.
For a page that asks for more authority, retry only a request explicitly challenged by the local middleware.
Keep incorrect password responses separate from expired grants.

- The password prompt disappears, but an administrator dialog appears over Home.
  A plugin scan ran during page initialization. Even after deferring it, mounting the stress-test panel enumerated drives and GPUs and fetched test status.
  Ask for the plugin list on opening Plugins. On the local desktop, mount the stress-test panel only after the person opens it and polkit approves.
  The real Qt window in a seat fixture that allowed cooling only exposed the unexpected prompt. I traced the startup calls in App.vue and StressTestsCard.vue. After the change, the page opened, the session check passed and direct plugin and stress requests still returned 403.
- A dependency check passes for the original Debian package but stops after the Lean Code source conversion.
  The generated Build-Depends also covered the bundled toolkit.
  Check the converted control file in the builder image before running the offline build.
  I compared the two control files after dpkg-checkbuilddeps reported python3-yaml.

## Check the time a person needs to answer

An immediate approval rule is useful for testing a protected action.
It leaves two failures invisible because it never makes the window or the helper wait.
Register a test agent for one window's process on the isolated bus.
Hold its answer for twenty seconds, then dismiss it.
Record the question, a second caller's elapsed time and the dismissal without recording the agent cookie.

- A second user waits behind an open administrator dialog and eventually sees an error about a missing helper.
  A synchronous polkit call occupied the only thread dispatching bus requests.
  Keep the invocation until the asynchronous authorization callback and check the original sender again before issuing the grant.
  Move bounded socket waits off the dispatch thread too.
  I checked this by requesting a grant as a second user while the test agent still held the first question.
  Keep an idle timer only while no calls are outstanding, then verify that bus activation starts a fresh helper.
- Resizing the window during authorization leaves the old contents on screen.
  A blocking bus call prevents Qt from servicing the window.
  Use a pending call watcher, keep the event loop running, guard against reentry and hold page input until the reply arrives.
  I checked this by capturing the same window at two sizes before the agent responded.
  A renderer automation call can itself wait for the dialog to close.
  Queue the click and take both pictures from the display server independently of the page.
- A running service with HTTPS disabled can look like a stopped daemon.
  Both lack the local session socket.
  Check the public handshake without credentials or redirects before choosing the explanation.
  Test password sign-in and its normal token provisioning both with HTTPS off and with local authorization denied.
