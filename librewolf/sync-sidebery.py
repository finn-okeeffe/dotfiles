#!/usr/bin/env python3
"""Push librewolf/sidebery-gruvbox.css into Sidebery's own extension storage.

Sidebery keeps its styles in `browser.storage.local` inside the extension
sandbox — NOT in the profile's `chrome/` directory. So editing
`sidebery-gruvbox.css` in this repo has no effect on its own: the file has
to be pushed into the running browser. `sync-sidebery.sh` does the whole
cycle (restart with marionette -> push -> restart clean); this script is
the push step and can also be used on its own against an already-running
browser started with `--marionette`.

Usage:  ./sync-sidebery.py [--shot out.png]
"""
import base64
import json
import os
import socket
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
CSS_FILE = os.path.join(HERE, "sidebery-gruvbox.css")
SIDEBERY_NAME = "Sidebery"
SIDEBERY_ID_FALLBACK = "{3c078156-979c-498b-8990-85f7987dd929}"
PROFILE_ROOT = os.path.expanduser("~/.config/librewolf/librewolf")
MARIONETTE_PORT = 2828

# Marionette speaks length-prefixed JSON: [type, id, name, params].
class Marionette:
    def __init__(self, host="127.0.0.1", port=MARIONETTE_PORT, timeout=90):
        self.sock = socket.create_connection((host, port), timeout=timeout)
        self.sock.settimeout(timeout)
        self.buf = b""
        self.next_id = 0

    def _recv_msg(self):
        while b":" not in self.buf:
            self.buf += self.sock.recv(65536)
        n, rest = self.buf.split(b":", 1)
        n = int(n)
        while len(rest) < n:
            rest += self.sock.recv(65536)
        payload, self.buf = rest[:n], rest[n:]
        return json.loads(payload)

    def cmd(self, name, params=None):
        self.next_id += 1
        payload = json.dumps([0, self.next_id, name, params or {}])
        self.sock.sendall(f"{len(payload)}:{payload}".encode())
        while True:
            r = self._recv_msg()
            if r[0] == 1 and r[1] == self.next_id:
                err, result = r[2], r[3]
                if err and isinstance(err, dict) and err.get("error"):
                    raise RuntimeError(json.dumps(err)[:300])
                return result


def find_profile_and_extension():
    """Return (profile_dir, sidebery_extension_id)."""
    profile, ext_id = None, SIDEBERY_ID_FALLBACK
    if not os.path.isdir(PROFILE_ROOT):
        return profile, ext_id
    for entry in sorted(os.listdir(PROFILE_ROOT)):
        d = os.path.join(PROFILE_ROOT, entry)
        ext_file = os.path.join(d, "extensions.json")
        if not os.path.isfile(ext_file):
            continue
        try:
            addons = json.load(open(ext_file)).get("addons", [])
        except (json.JSONDecodeError, OSError):
            continue
        for a in addons:
            name = (a.get("defaultLocale") or {}).get("name", "")
            if a.get("type") == "extension" and name.strip() == SIDEBERY_NAME:
                profile, ext_id = d, a["id"]
                return profile, ext_id
    return profile, ext_id


# Runs in the privileged chrome context: writes the stylesheet into both
# possible storage backends (JSON file and IndexedDB — which one is active
# depends on the build), then reloads the sidebar so the change shows up.
PUSH_SCRIPT = """
globalThis.__push = "pending";
let { ExtensionStorageIDB } = ChromeUtils.importESModule("resource://gre/modules/ExtensionStorageIDB.sys.mjs");
let { ExtensionParent } = ChromeUtils.importESModule("resource://gre/modules/ExtensionParent.sys.mjs");
let { ExtensionStorage } = ChromeUtils.importESModule("resource://gre/modules/ExtensionStorage.sys.mjs");
const [extId, css] = arguments;
const results = {};
ExtensionStorage.set(extId, {sidebarCSS: css}).then(() => results.json = "ok", () => results.json = "ERR");
(async () => {
  try {
    const ext = ExtensionParent.GlobalManager.getExtension(extId);
    const conn = await ExtensionStorageIDB.open(ExtensionStorageIDB.getStoragePrincipal(ext), ext.hasPermission("unlimitedStorage"));
    await conn.set({sidebarCSS: css});
    results.idb = "ok";
  } catch (e) { results.idb = "ERR"; }
  globalThis.__push = results;
})();
return "started";
"""

RELOAD_SCRIPT = """
const el = document.getElementById('sidebar');
return JSON.stringify({open: !!el && el.hasAttribute('open')});
"""


def press(m, *keys):
    actions = []
    for k in keys:
        if k.startswith("^"):
            actions += [
                {"type": "keyDown", "value": "\ue009"},
                {"type": "keyDown", "value": k[1:]},
                {"type": "keyUp", "value": k[1:]},
                {"type": "keyUp", "value": "\ue009"},
            ]
        else:
            actions += [{"type": "keyDown", "value": k}, {"type": "keyUp", "value": k}]
    m.cmd("WebDriver:PerformActions", {"actions": [{"type": "key", "id": "kbd", "actions": actions}]})


def main():
    shot = None
    if "--shot" in sys.argv:
        shot = sys.argv[sys.argv.index("--shot") + 1]

    if not os.path.isfile(CSS_FILE):
        sys.exit(f"stylesheet not found: {CSS_FILE}")
    css = open(CSS_FILE).read()

    profile, ext_id = find_profile_and_extension()
    print(f"profile : {profile or '(not found)'}")
    print(f"ext id  : {ext_id}")

    m = Marionette()
    m._recv_msg()
    m.cmd("WebDriver:NewSession", {"capabilities": {}})
    m.cmd("Marionette:SetContext", {"value": "chrome"})
    m.cmd("WebDriver:ExecuteScript",
          {"script": PUSH_SCRIPT, "args": [ext_id, css], "sandbox": "system", "newSandbox": False})
    time.sleep(3)

    # reload the sidebar so the new stylesheet is applied
    press(m, "^e")
    time.sleep(1.5)
    press(m, "^e")
    time.sleep(2)

    if shot:
        r = m.cmd("WebDriver:TakeScreenshot", {"full": False})
        with open(shot, "wb") as f:
            f.write(base64.b64decode(r.get("screenshot") or r.get("value")))
        print(f"screenshot: {shot}")

    # verify what actually landed on disk
    if profile:
        store = os.path.join(
            profile, "browser-extension-data", ext_id, "storage.js")
        if os.path.isfile(store):
            try:
                stored = json.load(open(store)).get("sidebarCSS", "")
            except (json.JSONDecodeError, OSError):
                stored = ""
            if stored:
                same = stored == css
                print(f"stored   : {len(stored)} bytes, matches file: {same}")
                print(f"palette  : {'--gb-bg0:' in stored}")
            else:
                print("stored   : (could not read storage.js)")
        else:
            print("stored   : storage.js not found (browser may still be writing)")
    print("done — restart LibreWolf (without --marionette) to see it")


if __name__ == "__main__":
    main()
