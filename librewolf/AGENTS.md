# AGENTS.md — LibreWolf configuration

Working notes for anyone (human or agent) changing this directory. It records
the parts that are easy to get wrong and that have already cost debugging
time. Keep it current: when you learn something the hard way, add a line here.

## What this is

LibreWolf on Fedora, themed gruvbox dark hard to match the Neovim and kitty
configs, with a Sidebery sidebar (tabs + bookmarks) on the right and cherry
blossom artwork in the new tab page and along the top of the sidebar.

## Files and where they end up

| File | Lands in | Applies |
|---|---|---|
| `chrome/userChrome.css` | `<profile>/chrome/userChrome.css` | browser UI (XUL) |
| `chrome/userContent.css` | `<profile>/chrome/userContent.css` | web pages, new tab |
| `chrome/img/cherry-blossom.png` | symlink → `../../../backgrounds/cherry-blossom.png` | new tab artwork |
| `chrome/img/cherry-blossom-band.webp` | copied into the CSS as base64 | sidebar band |
| `user.js` | `<profile>/user.js` | prefs, written at every start |
| `sidebery-gruvbox.css` | Sidebery extension storage | sidebar styling |
| `install.sh` | — | creates the symlinks above |
| `install.ps1` | — | Windows: copies the files, generates `backgrounds.css`, sets up Sidebery |
| `sync-sidebery.sh` / `.py` | — | pushes the sidebar CSS into the browser |

Profile: `~/.config/librewolf/librewolf/tbiv70lo.default-release/`. `chrome/`
and `user.js` there are symlinks into this repo; `install.sh` recreates them
and picks the active profile out of `profiles.ini` on its own. A second
profile (`z5iz6dkb.default`) exists but is not the one in use.

## Three separate CSS worlds — the vars do not cross

This is the single most important thing to know. The three stylesheets are
loaded into three different documents, and none of them can see the others'
custom properties.

1. **`chrome/userChrome.css`** — the browser's own document: an XHTML root
   and `<body>` with a mix of XUL and HTML elements inside. It declares no
   default `@namespace`, so plain selectors match both kinds.

2. **`chrome/userContent.css`** — ordinary web content, scoped with
   `@-moz-document url("about:newtab")`.

3. **`sidebery-gruvbox.css`** — Sidebery's extension document. It **cannot
   see** the `--gb-*` palette from `userChrome.css`. This file therefore
   carries its own copy of the palette in `:root`. Change the palette in
   `userChrome.css` and you must change it here too.

An undefined `var()` makes the declaration invalid at computed-value time, and
the browser drops the whole declaration — the rule looks present in the file
and paints nothing. That is exactly how the active-tab highlight disappeared
once. Always define locally, or give a fallback: `var(--gb-bg2, #504945)`.

## Traps already paid for

- `!important` inside a multi-layer `background` shorthand invalidates the
  entire declaration. It belongs at the very end of the shorthand, where it
  applies to all layers.
- An inset box-shadow is clipped to the padding box, so `inset 3px 0 0 red`
  leaves a 3px *gap* on the left rather than drawing a bar. Edge bars are
  painted with a gradient: `linear-gradient(90deg, var(--gb-red2) 0 3px, var(--gb-bg2) 3px)`.
- **Never declare a default `@namespace` in `userChrome.css`.** With the XUL
  namespace as default, *every* selector without a type — `:root`, `#id`,
  `.class` — matches XUL elements only. The root, `<body>` and the whole URL
  bar are XHTML, so the palette in `:root` silently never applied and the
  chrome fell back to Firefox's own colours. Type selectors work fine
  without any namespace.
- Firefox renames its theme variables and ids (`--toolbar-bgcolor` became
  `--toolbar-background-color`, `#urlbar-background` became
  `.urlbar-background`, `[focused="true"]` became `[focused]`). When a rule
  stops working, grep the CSS in `/usr/share/librewolf/{,browser/}omni.ja`.
- userChrome is a *user* sheet: without `!important` it loses to Firefox's
  own rules.
- The address-bar dropdown is painted by `.urlbarView-background` (joined to
  `#urlbar[open] > .urlbar-background`), not by `.urlbarView`. A background on
  `.urlbarView` alone does nothing, and the dropdown came out `bg2`, the same
  colour as the selected row, so the selection disappeared.
- Running `install.ps1` from WSL: `powershell.exe`/`pwsh.exe` may not be on
  PATH, and backslashes in `\\wsl.localhost\...` get mangled when the command
  is quoted inline. Call it by full path from a script:
  `"/mnt/c/Program Files/PowerShell/7/pwsh.exe" -NoProfile -ExecutionPolicy Bypass -File "$(wslpath -w install.ps1)" -Restart`
  (run from `/mnt/c`, so Windows does not start in a UNC directory). The distro
  is `FedoraLinux-42`.
- `display: contents` does not work on XUL boxes, so the sidebar cannot be
  hoisted out of `#browser` into the window's box layout. `position:
  absolute` is the way out (see "Full-height sidebar").
- Sidebery's styles apply when the sidebar reloads, not the instant storage
  changes. Toggle the sidebar (Ctrl+E twice) to force a reload.
- Sidebery's active storage backend differs between builds — write the JSON
  file *and* IndexedDB, as `sync-sidebery.py` does. Here it is IndexedDB
  (`ExtensionStorageIDB.migrated` is set), so `storage.js` proves nothing:
  verify by reading IndexedDB back.
- Firefox's revamped sidebar uses a `<sidebar-panel-header>` custom element;
  the old `#sidebar-header` id no longer exists. Both are hidden in
  `userChrome.css`.

- **Windows needs copies, not symlinks into WSL.** `userChrome.css` loads through
  such a link, but `userContent.css` and its images do not (content processes are
  sandboxed), and Windows cannot follow the Linux symlink `cherry-blossom.png`.
- The `background-image` in `userContent.css` must not be `!important`: that
  beats animations, and `backgrounds.css` picks its image with one.
- With `privacy.resistFingerprinting`, pages do not see Alt: Vimium takes Alt+X as `x` and
  Alt+digit as a count, and it wins over extension shortcuts on web pages. Ctrl+E loses to
  Vimium too, so `install.ps1` binds the sidebar to F1.

## Full-height sidebar

The sidebar (`#sidebar-box`) sits inside `#browser`, i.e. *below* the nav
bar, so by default it only covers the lower part of the window and the nav
bar runs the full width. `userChrome.css` takes the box out of flow:

- `#browser` gets `position: static`, so the absolutely positioned sidebar
  positions itself against the window body (which is `position: relative`)
  and can reach the top of the window.
- `#sidebar-box` gets `position: absolute; inset-block: 0` and is anchored
  to the inline end (the right, because `sidebar.position_start = false`).
- The nav bar and the content area give up the same width on that side, so
  the top bar stops at the sidebar instead of running underneath it. Both
  rules are guarded by
  `:root:not([inDOMFullscreen]):has(#sidebar-box:not([hidden]))`, so
  everything goes back to normal when the sidebar is closed *and* in
  fullscreen video, where Firefox collapses the sidebar without `[hidden]`.
- The width is one variable, `--gb-sidebar-width` (on `:root`). CSS cannot read the width the splitter writes into
  the element's inline style, so **the splitter is hidden** and the sidebar
  is resized by editing the variable. Do not "restore" the splitter: the
  nav bar would no longer line up with it.

## Sidebery specifics

Selectors that matter (read from the installed Sidebery 5.7.0's
`styles/sidebar.css`):

- Rows: `.Tab .body`, `.Tab[data-active=true] .body`, `.Tab .title`
- Bookmarks: `.BookmarkNode > .body`
- New-tab button area: `.TabsPanel .new-tab-btns`, `.TabsPanel .new-tab-btn`
- Nav row: `.NavigationBar.-top` (stretched over the blossom band)
- Root frame: `#root` (paints the band)

Sidebery's own theme variables are the knobs for its built-in styles:
`--s-frame-bg`, `--s-frame-fg`, `--s-toolbar-bg/fg/border`,
`--s-act-el-bg/fg/border`, `--s-popup-bg/fg/border`, `--s-accent`.
Set these for general colouring; use explicit rules for the active tab.

## Applying a change

```sh
cd ~/dev/dotfiles/librewolf

# sidebar CSS — must be pushed, editing the file alone does nothing
./sync-sidebery.sh                 # restart, push, restart clean
./sync-sidebery.sh --shot sidebar.png

# chrome CSS and prefs — symlinked, restart the browser
pkill -TERM -x librewolf
setsid /usr/share/librewolf/librewolf &
```

`userChrome.css` and `userContent.css` need a restart to take effect
(`toolkit.legacyUserProfileCustomizations.stylesheets` is on). `user.js` is
re-read at every start.

If Sidebery's styles get reset, paste the file by hand: Sidebery settings →
Styles editor → *Sidebar style*.

## Debugging

Launch with automation attached:

```sh
MOZ_REMOTE_ALLOW_SYSTEM_ACCESS=1 setsid /usr/share/librewolf/librewolf --no-remote --marionette
```

- Marionette listens on port 2828 and speaks length-prefixed JSON:
  request `[0, id, name, params]`, response `[1, id, error, payload]`.
  `sync-sidebery.py` contains a complete minimal client.
- `WebDriver:ExecuteScript` with `{"sandbox": "system", "newSandbox": False}`
  runs in the privileged chrome context — required for writing extension
  storage. Plain `WebDriver:ExecuteScript` cannot run inside a
  `moz-extension://` document.
- In the chrome context there is no top-level `await`. Kick off the promise
  and read the result from `globalThis` afterwards.
- `WebDriver:TakeScreenshot` returns a base64 PNG.
- Wayland ignores programmatic resizes. Launch with `MOZ_ENABLE_WAYLAND=0`
  to use `WebDriver:SetWindowRect`; the size persists in the window store.
- **Red stripes in the URL bar mean Firefox is being controlled by
  automation.** Not a theme bug. Always finish by restarting without
  `--marionette`.
- Stop the browser with `pkill -TERM -x librewolf`. Never `pkill -f` — it
  matches the calling shell as well.

Bookmarks and history live in the profile's `places.sqlite`, not in the repo.

## Decisions to keep

These were chosen deliberately. Do not undo them without asking.

- **Bitwarden is the only password manager.** The built-in one stays off:
  `signon.rememberSignons`, `signon.autofillForms`, `signon.autofillForms.http`,
  `browser.formfill.enable`, `extensions.formautofill.*`.
- **DRM stays on** for streaming (`media.eme.enabled`), while LibreWolf's
  other hardening is left alone.
- **Search engine is DuckDuckGo No-AI** (`noai.duckduckgo.com`). Nothing in
  this directory sets it — it is the browser's own default, so do not add a
  search-engine override here unless asked.
- **Sidebar on the right** (`sidebar.position_start = false`), native
  bookmarks bar hidden.
- **Sidebery, not native vertical tabs** — it puts tabs and bookmarks in one
  sidebar.
- Chrome-only extensions (ChatGPT, Claude, YouTube Pop Out Player, Power
  Automate, GNOME Shell integration) cannot be installed and are skipped.

## Palette

Gruvbox dark hard, matching `kitty/colors.gruvbox-dark-hard.conf` and
`nvim`'s gruvbox theme. Keep `userChrome.css` and `sidebery-gruvbox.css` in
agreement.

```
--gb-bg0h:   #1d2021    --gb-fg:     #ebdbb2    --gb-red:   #cc241d
--gb-bg0:    #282828    --gb-fg2:    #d5c4a1    --gb-red2:  #fb4934
--gb-bg1:    #3c3836    --gb-gray:   #a89984
--gb-bg2:    #504945    --gb-gray2:  #928374
--gb-bg3:    #665c54
```

## Artwork

Source painting: `backgrounds/cherry-blossom.png` (3840×2160).

Sidebar band asset:

```sh
magick backgrounds/cherry-blossom.png -resize 928x522 -quality 82 art_band.webp
```

It is embedded in `sidebery-gruvbox.css` as a base64 data URI, because an
extension page cannot load a `file://` image. Regenerate the asset, re-embed
it, and run `./sync-sidebery.sh`.

The band is drawn at its natural size (`background-size: 100% auto`), so a
different aspect ratio shows more or less of the painting. `cover` crops and
zooms, which the user disliked.

## Repo etiquette

This repo contains unrelated work in other directories, and those files are
often modified in the working tree. Commit only what belongs to this
directory:

```sh
git add librewolf/
git commit -m "..." -- librewolf/
```

Never `git add -A` at the repository root.
