# LibreWolf config (Gruvbox Dark Hard)

Symlinked into the active profile by `install.sh`:

- `chrome/` → `<profile>/chrome` — `userChrome.css` (browser UI), `userContent.css`
  (new tab page), `img/` (sidebar band, and a symlink into the repo's `backgrounds/`)
- `user.js` → `<profile>/user.js` — prefs: Sidebery sidebar on the right, bookmarks
  bar hidden, DRM on, built-in password manager off (Bitwarden only), stylesheet
  loading + Browser Toolbox enabled, previous session restored at startup
- `sidebery-gruvbox.css` — the CSS pasted into Sidebery's *Settings → Styles editor*
  (Sidebery stores its own styles in extension storage; this file is the source copy)
- `sync-sidebery.sh` / `sync-sidebery.py` — push `sidebery-gruvbox.css` from this repo
  into the running browser (see below)

## Windows

`install.ps1` is the Windows counterpart of `install.sh` + `sync-sidebery.sh`:

```powershell
powershell -ExecutionPolicy Bypass -File \\wsl.localhost\<distro>\home\<user>\git\dotfiles\librewolf\install.ps1 -Restart
```

It *copies* everything into the active profile, so LibreWolf does not need WSL at
run time; re-run it after changing this directory or `backgrounds/`. It also installs
Sidebery if missing, pushes `sidebery-gruvbox.css`, adds a Bookmarks panel and sets the
shortcuts below. Ctrl+Q quits (Windows defaults to Ctrl+Shift+Q), since the theme hides the
window buttons. Sidebery needs the
bookmarks permission granted by hand, by clicking the Bookmarks panel once.

- `-Restart` closes every LibreWolf window first and reopens the browser afterwards
- `-SkipSidebery` only copies files, and works while LibreWolf is open

### Shortcuts set by install.ps1

| Keys | Action |
|---|---|
| F1 | open/close the sidebar (Ctrl+E on Linux) |
| Alt+A | search tabs (Down then Enter opens a match; "Nothing found": Enter jumps to the panel that has one) |
| Alt+, / Alt+. | previous/next panel (Sidebery default) |
| Alt+Q | previously active panel |
| Alt+W | previously active tab |
| Ctrl+Shift+F1 … F9 | switch to panel 1–9 (not 7: F7 is caret browsing) |
| Ctrl+Alt+F1 … F9 | move the selected/active tab to panel 1–9 (not 7) |
| Alt+C | unload all tabs in inactive panels |
| Ctrl+Alt+O / Ctrl+Alt+R | activate / reset the selection |
| Ctrl+Q | quit |

LibreWolf's fingerprinting protection hides Alt from pages, so Vimium takes Alt+X as `x`
and Alt+digits as counts: only use Alt with keys Vimium does not map. Vimium also beats
Ctrl+E and Ctrl+Y on web pages, hence F1 for the sidebar.

## New tab background

The artwork covers the whole page. Both installers generate `chrome/backgrounds.css`,
which picks one image at random per new tab (CSS `random()` choosing a frame of a paused
animation). On Windows every image in `backgrounds/` is copied into the profile; on Linux
`chrome/img/backgrounds` is a symlink to the repo's `backgrounds/` directory. Re-run the
platform's installer after adding or removing images.

## Syncing the Sidebery styles

Sidebery keeps its styles in `browser.storage.local` **inside the extension
sandbox**, not in the profile's `chrome/` directory. Editing
`sidebery-gruvbox.css` therefore does nothing on its own — it has to be
pushed into the browser, which is what `sync-sidebery.sh` is for:

```sh
./sync-sidebery.sh            # restart with marionette, push, restart clean
./sync-sidebery.sh --shot sidebar.png
```

It restarts LibreWolf with `--marionette`, writes the stylesheet into both
possible storage backends (JSON file *and* IndexedDB — which one is active
depends on the build), reloads the sidebar, reads the stylesheet
back from IndexedDB and fails if it does not match the repo file, and finally restarts LibreWolf without automation.

If you ever edit the styles by hand instead: Sidebery settings → Styles
editor → *Sidebar style* → paste the file.

## Sidebery

Tabs + collapsible groups + bookmarks tree in one sidebar. Sidebery's stored
config was seeded with a gruvbox-styled sidebar containing Tabs and Bookmarks
panels, plus a cherry blossom band at the top (nav bar stretched over a 144px
band showing the active panel's name; blossom fades into the dark above the tab list). If it ever resets:
Sidebery settings → Styles editor → paste `sidebery-gruvbox.css` into
"Sidebar style" (the blossom band is embedded as a data URI; regenerate with
`magick backgrounds/cherry-blossom.png -resize 928x522 -quality 82
librewolf/chrome/img/cherry-blossom-band.webp` from the repo root).
Keybinding: **Ctrl+E** opens the sidebar.

### The sidebar runs the full window height

While the sidebar is open it covers the whole height of the window, and the
nav bar stops where the sidebar starts instead of running the full width.
`userChrome.css` does this by taking `#sidebar-box` out of the flow
(`position: absolute`) and giving the nav bar and the content area the same
inset.

The width is the `--gb-sidebar-width` variable in `userChrome.css` (340px);
because CSS cannot read the width the sidebar splitter writes into the
element's inline style, the splitter is hidden and the variable is the only
way to resize the sidebar. Closing the sidebar (Ctrl+E) restores the normal
full-width layout.

### The `--gb-*` palette must be defined locally

Sidebery renders inside its own extension document, so the custom properties
defined in `chrome/userChrome.css` are **not** visible to it. A reference like
`background: var(--gb-bg2)` is invalid at computed-value time when `--gb-bg2`
is undefined — the whole declaration is silently dropped, so the rule looks
present in the file but paints nothing. That is what silently removed the
active-tab highlight once already.

`sidebery-gruvbox.css` therefore carries its own copy of the gruvbox palette
in `:root` (`--gb-bg0` … `--gb-red2`). Keep it in sync with the palette block
in `chrome/userChrome.css`.

The active tab is highlighted with a lighter body (`--gb-bg2`), a bold
`--gb-fg` title and a 3px `--gb-red2` bar on the leading edge. The bar is
painted with a gradient, not an inset box-shadow: inset shadows are clipped to
the padding box, so `inset 3px 0 0 red` punches a *gap* in the row instead of
drawing a bar on it.

## Theming workflow

`toolkit.legacyUserProfileCustomizations.stylesheets` is on, so edits to
`userChrome.css` / `userContent.css` apply after a restart. The Browser Toolbox
(Ctrl+Shift+Alt+I, `devtools.chrome.enabled`) is available for live selector work.
