# LibreWolf config (Gruvbox Dark Hard)

Symlinked into the active profile by `install.sh`:

- `chrome/` → `<profile>/chrome` — `userChrome.css` (browser UI), `userContent.css`
  (new tab page), `img/` (images, symlinked into `../backgrounds/`)
- `user.js` → `<profile>/user.js` — prefs: Sidebery sidebar on the right, bookmarks
  bar hidden, DRM on, built-in password manager off (Bitwarden only), stylesheet
  loading + Browser Toolbox enabled
- `sidebery-gruvbox.css` — the CSS pasted into Sidebery's *Settings → Styles editor*
  (Sidebery stores its own styles in extension storage; this file is the source copy)

## Sidebery

Tabs + collapsible groups + bookmarks tree in one sidebar. Sidebery's stored
config was seeded with a gruvbox-styled sidebar containing Tabs and Bookmarks
panels, plus a cherry blossom band at the top (nav bar stretched over a 96px
band; blossom fades into the dark above the tab list). If it ever resets:
Sidebery settings → Styles editor → paste `sidebery-gruvbox.css` into
"Sidebar style" (the blossom band is embedded as a data URI; regenerate with
`magick backgrounds/cherry-blossom.png -crop 2400x1000+150+150 +repage
-resize 500x192 img/cherry-blossom-band.webp` if the crop changes).
Keybinding: **Ctrl+E** opens the sidebar.

## Theming workflow

`toolkit.legacyUserProfileCustomizations.stylesheets` is on, so edits to
`userChrome.css` / `userContent.css` apply after a restart. The Browser Toolbox
(Ctrl+Shift+Alt+I, `devtools.chrome.enabled`) is available for live selector work.
