// Custom overrides for LibreWolf (written by migration on 2026-11-29)
// These take precedence over LibreWolf's central config because they are user-branch prefs.

// --- DRM: allow Netflix/Spark/TVNZ etc. ---
user_pref("media.eme.enabled", true);
user_pref("media.gmp-widevinecdm.enabled", true);
user_pref("media.eme.require-app-approval", false);

// --- Custom UI styling (userChrome.css) ---
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);

// --- Layout: Sidebery sidebar on the right; hide native bookmarks bar ---
user_pref("sidebar.position_start", false);
user_pref("browser.toolbars.bookmarks.visibility", "never");

// --- Browser Toolbox for live CSS development ---
user_pref("devtools.chrome.enabled", true);
user_pref("devtools.debugger.remote-enabled", true);
user_pref("devtools.debugger.prompt-connection", true);

// --- Session restore: reopen the previous windows and tabs at startup ---
user_pref("browser.startup.page", 3);

// --- Passwords: Bitwarden only; disable the built-in manager completely ---
user_pref("signon.rememberSignons", false);
user_pref("signon.autofillForms", false);
user_pref("signon.autofillForms.http", false);
user_pref("signon.privateBrowsingCapture.enabled", false);
user_pref("browser.formfill.enable", false);
user_pref("extensions.formautofill.addresses.enabled", false);
user_pref("extensions.formautofill.creditCards.enabled", false);
