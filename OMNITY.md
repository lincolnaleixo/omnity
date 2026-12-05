# Omnity

Lincoln's fork of Ghostty. Branch `feat/remote-drop` adds:

- `macos-remote-drop = true`: dropping files, or pasting files or an image,
  into a surface whose foreground process is `ssh <host>` uploads them to
  `~/uploads` on that host and types the remote paths. A progress pill shows
  in the bottom-right corner.
- `macos-image-viewer = true`: cmd+click an image path to view it over the
  terminal, with a filmstrip of the other image paths on screen; over ssh the
  images are read from the host. Image URLs and CleanShot share links open
  there too. Cmd+click works inside tmux (no shift needed).
- `macos-window-switcher-host = omni` (default; `off` disables): hold Option and press Tab to open a
  cmd+tab style panel of the tmux windows on that host (grouped by session, state dot, last lines of the
  selected window, in the terminal font and colors via tmux-switch --preview ... --ansi); Tab or Shift+Tab move, releasing Option switches, Esc cancels. Data comes from
  `/home/robot/.local/bin/tmux-switch` over ssh (own ControlMaster, `~/.ssh/omnity-switch-%C`); the key is
  swallowed in a local event monitor only when a terminal is focused (no Accessibility permission needed).
  Press M (cmd+M or just M while Option is held) to move the selected window to another session (picker with
  the existing sessions and always a "+ New session..." row that opens a name field (Enter creates and moves; typing a
  new name also shows it first); also right-click a row: Move to, New session...), via
  `tmux-switch --sessions` and `--move @id session`; the panel waits for Enter or Esc while the picker is open.
  Code in `macos/Sources/Features/Window Switcher/`.
- `macos-tmux-session-tabs = true` (default) and `macos-tmux-session-order = ecom,youtube,personal,tools`: a slim tab bar
  under the titlebar of a window whose foreground process is `ssh <macos-window-switcher-host>` (and tmux has a client):
  one tab per tmux session (listed ones first, then alphabetical, never MRU), window count, busy/bg dots, a yellow badge
  with the number of waiting windows, hover card with the windows. Click or cmd+1...9 switches session (only in those
  windows; ctrl+cmd+1...9 jump to the native tab, cmd+shift+[ / ] stay native); right-click: Rename session, New window,
  Close session (confirm). Uses the switcher's data (`WindowSwitcher.shared`, `TmuxSwitchClient`) and the host's
  `tmux-switch --session | --rename | --new-window | --kill-session`. Code in `macos/Sources/Features/Session Tabs/`.
- Host stats at the right end of the session tab bar (`Session Tabs/HostStats.swift`): omni's CPU, memory and disk in one dim
  line (amber from 80%, red from 90%, hover for load, GB and top process), read over the switcher's ssh connection
  (/proc and df, nothing installed; CPU/MEM every 5 s, disk every 60 s, paused when Omnity is in the background).
  Labels, then the whole block, drop when the tabs need the room. `OMNITY_HOST_STATS_FIXTURE=<file>` feeds it a captured output.
- Several tmux clients (another Mac, another window): Omnity passes its window's ssh source port (`lsof` of the foreground `ssh`)
  as `tmux-switch --peer PORT`, which puts that window's own client first, so the sidebar and tab bar follow THIS window, not the
  client with the latest activity. In the sidebar's unit view the current window's in-progress task is the first Now row ("this window").
- Lessons: never assume the tmux client with the latest activity is this window (several clients exist: pass the window's own ssh
  port to `tmux-switch --peer`); a cached host reading needs an age limit (`HostDiskCache`), or a failed refresh leaves an old value
  on screen as if it were current.
- Lesson: a local event monitor returns `OmnityMonitor.run(self, event) { $0.handle($1) }`, never `handle(event) ?? event`
  (that turns a swallowed key back into the event: tmux got option+digit as well as Omnity's `--go`).
- Lesson: never `Process.waitUntilExit()` off the main thread (it spins a run loop that may never see the exit; on 2026-10-11 it froze the session tab bar on an old snapshot); use `terminationHandler` + a semaphore, and every in-flight flag needs an age limit (15 s). Gate: `WindowSwitcherTests.noWaitUntilExitInOmnityFeatures`.
- Option+digit belongs to tmux (M-1...9); the sidebar jumps to Now row N with control+option+N.
- Which unit a window belongs to comes from the host: `tmux-switch --json` adds `unit` to each window (folder named like the
  window, else `~/.config/omni/window-units`, the rule of `session-unit`); the hard-coded aliases serve old snapshots only.
  Unit mode ends with a collapsed README section (from `omni-unit-context`'s `readme`), remembered per unit.
- The README section skips the title and the header metadata, lists other metadata as a key/value grid, and renders headings,
  nested bullets ("Label:" in medium), tables, inline code and short links. Screenshots: ReadmeShotsTests with
  TEST_RUNNER_OMNITY_README_SHOTS=<out> TEST_RUNNER_OMNITY_README_FIXTURES=<dir of .md>.
- Sidebar rule: every task and every agent window appears once in the whole panel (an in-progress task carries its waiting window's question on its Now row), an empty section is not drawn, zero counts are left out of sentences, and a list's empty state starts at the same left edge as its title (gates: SidebarTests `everyItemAppearsOnceInEveryStyleAndMode`, `rowsAndEmptyStateShareTheLeadingInset`).
- Name Omnity (menu bar via `omnity-build.sh`, app menu, About, quit dialog), bundle id `com.lincolnaleixo.omnity`, orange icon.
- Sparkle updates disabled (never pulls Ghostty releases).

Every change is marked with an `Omnity:` comment.

## Releases and updates

Every commit pushed to `feat/remote-drop` becomes a release by itself:
robots-mac-server runs `omnity-release.sh` every 10 minutes (launchd,
`~/Library/LaunchAgents/com.lincolnaleixo.omnity-release.plist`, log in
`~/Library/Logs/omnity-release.log`). It builds with `omnity-build.sh` and publishes
`Omnity.zip` as a GitHub release (newest 5 kept). Each Omnity checks at launch and every 15 minutes,
installs a newer release in `/Applications` in the background and shows "Omnity update
ready" with a Restart button (× hides it until next launch). It never restarts by itself.

Builds are signed with a self-signed identity, "Omnity Self Signing", kept in
`~/Library/Keychains/omnity-signing.keychain-db` on robots-mac-server (passwordless, so launchd
can unlock it). macOS keys privacy permissions to the signing identity, so a fixed identity
keeps Documents and microphone access across updates. If the keychain is lost, create a new
identity with the same name: every Mac asks for the permissions once more.

## Monthly upstream merge

Build host: robots-mac-server, `~/Developer/omnity`.

1. `git fetch upstream && git merge upstream/main` (fix conflicts; search `Omnity:`).
2. `./omnity-build.sh` (zig builds the library, an Xcode scheme build makes the app, then it is
   named and re-signed as `zig-out/Omnity.app`; needs Xcode, Metal Toolchain and the Zig in
   `build.zig.zon`).
3. Run the tests: `cd macos && xcodebuild test -project Ghostty.xcodeproj -scheme Ghostty -arch arm64
   -only-testing:GhosttyTests/RemoteDropTests -only-testing:GhosttyTests/ImageViewerTests SYMROOT=$PWD/build`.
4. Try `zig-out/Omnity.app`: drop in a local window (local path); drop in `ssh omni` (remote path, pill);
   CleanShot Cmd+V in `ssh omni` (remote path); cmd+click an image path and a CleanShot link inside
   tmux (viewer with filmstrip); hold right Option and dictate.
5. `git push origin feat/remote-drop`; the release and the updates follow by themselves.

Traps (2026-11-05 merge):

- Upstream moves the minimum Zig (`build.zig.zon`): `brew upgrade zig` on robots-mac-server before building (0.17.x now). The release agent uses `/opt/homebrew/bin`, so it follows.
- Upstream wraps `include/ghostty.h` in `assume_nonnull`: every Omnity pointer that can be NULL (a struct field, a return) needs `GHOSTTY_NULLABLE`, or Swift fails with "missing argument" / "cannot use optional chaining" in `SwitcherFont.swift`.
- A merge that touches `.github/workflows` is refused from this Mac's gh token (no `workflow` scope): push with omni's token (`gh auth token` piped over ssh into `git -c http.extraHeader=...`).
- Test classes to run after a merge: RemoteDrop, ImageViewer, WindowSwitcher, Sidebar, SessionTabs, HostStats, Dictation, BareLink.
- The release has been silent since a failure of the last step: `omnity-build.sh` ends `Omnity Self Signing: no identity found` when macOS drops the user trust of the self-signed cert (`security find-identity -p codesigning ~/Library/Keychains/omnity-signing.keychain-db` shows CSSMERR_TP_NOT_TRUSTED; 2026-11-09 to 2026-12-05 no release). Check `grep -E 'released|no identity' ~/Library/Logs/omnity-release.log` and `gh release list` BEFORE the merge; the fix needs root: `sudo security add-trusted-cert -d -r trustRoot -p codeSign -k /Library/Keychains/System.keychain <cert.pem>` (same cert, so Macs keep their permissions). Working fix (2026-12-05): plain ssh `sudo` fails ("no user interaction was possible"); run it in the GUI session, `sudo -S launchctl asuser 501 security add-trusted-cert -d -r trustRoot -p codeSign -k /Library/Keychains/System.keychain cert.pem` in the background, then the "Certificate Trust Settings" dialog opens on the Mac: fill its password field through System Events (focus text field 2 of the SecurityAgent window, keystroke, click Update Settings). Then `launchctl kickstart gui/501/com.lincolnaleixo.omnity-release` (without `-k`, which kills a running build).

## Not tested yet

- Upload failure (network down or host off): expect a red pill with the error for 5 s,
  then the local path typed. Untested as of 2026-10-03.
- Self-update end to end: first run 2026-10-05 (release built by launchd, picked up by the app).
- robots-macbook still runs a build without the updater: install the latest release once by hand.
