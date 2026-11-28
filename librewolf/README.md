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
panels. If it ever resets: Sidebery settings → Styles editor → paste
`sidebery-gruvbox.css` into "Sidebar style". Keybinding: **Ctrl+E** opens the sidebar.

## Theming workflow

`toolkit.legacyUserProfileCustomizations.stylesheets` is on, so edits to
`userChrome.css` / `userContent.css` apply after a restart. The Browser Toolbox
(Ctrl+Shift+Alt+I, `devtools.chrome.enabled`) is available for live selector work.
