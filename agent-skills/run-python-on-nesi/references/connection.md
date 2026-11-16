# Connecting to NeSI

## SSH setup on SCANBK24 (WSL)

`~/.ssh/config` has these entries:

```
Host nesilander
    HostName lander.hpc.nesi.org.nz
    User finnokeeffe
    ServerAliveInterval 60
    ControlPersist 8h

Host nesi
    Hostname login.hpc.nesi.org.nz
    User finnokeeffe
    ProxyCommand ssh -W %h:%p nesilander
    ServerAliveInterval 60
    ControlPersist 8h
    IdentityFile ~/.ssh/nesi_key

Host *
    ControlMaster auto
    ControlPath ~/.ssh/sockets/ssh_mux_%h_%p_%r
```

- When the master connections are up, their sockets are `~/.ssh/sockets/ssh_mux_login.hpc.nesi.org.nz_22_finnokeeffe` and `..._lander.hpc.nesi.org.nz_22_finnokeeffe`.
- The old `mahuika` and `lander` host names (`*.mahuika.nesi.org.nz`, `lander.nesi.org.nz`) belong to the retired platform. Don't use them.

## Authentication

The lander accepts only keyboard-interactive and GSSAPI logins, not keys. Finn signs in through a browser device code:

```
Authenticate at https://iam.nesi.org.nz?user_code=XXXX-XXXX and press ENTER.
```

The domain sometimes shows as `iam.nznesi.io`.

- **Password prompt instead of a code:** about half the time the server shows a `Password:` prompt instead. Tell Finn not to type his password there. Six failed logins in five minutes lock the account for four hours. He should press Ctrl+C and run `ssh nesi` again.
- **What agents can't do:** agents can't complete either prompt, and NeSI's rules forbid agents logging in independently. All agent commands go over Finn's open master connection, so always pass `-o BatchMode=yes` so a missing connection fails rather than hangs.

## Is the connection up?

```bash
ssh -o BatchMode=yes -o ConnectTimeout=15 nesi hostname   # prints e.g. login03.hpc.nesi.org.nz
ls ~/.ssh/sockets/                                         # empty means no master connection
```

Signs that it is down:

- `Connection closed by UNKNOWN port 65535`
- `Permission denied (gssapi-keyex,gssapi-with-mic,keyboard-interactive)`
- an empty sockets folder

Ask Finn: "Please run `ssh nesi` in a terminal and leave it open. NeSI's 2FA means I can't log in myself." Then continue once he says he has reconnected.

## Why connections drop

- Laptop sleep, a Wi-Fi change or a WSL network reset kills the master connection. `ServerAliveInterval 60` makes the drop show up quickly rather than leaving a frozen session.
- Finn's terminal is often a zellij pane titled "nesi" in session `ccnz-dev`. Sending `echo keepalive` to it does not stop drops caused by sleep or a network change.

## Resuming after a drop

Jobs keep running on NeSI when the connection drops. Only transfers and polling are lost.

For a download that must finish, run a background watcher. It waits up to 90 minutes for Finn to reconnect, then resumes the download. Don't run it if Finn has left the session; tell him what remains instead.

Downloads need no review. Never use this watcher for uploads or any other command that writes to NeSI.

```bash
SOCK="$HOME/.ssh/sockets/ssh_mux_login.hpc.nesi.org.nz_22_finnokeeffe"
DEADLINE=$(( $(date +%s) + 5400 ))   # 90 minutes, about how long Finn may take to notice
until [ -S "$SOCK" ] && ssh -o BatchMode=yes -o ConnectTimeout=20 nesi hostname 2>/dev/null | grep -q hpc; do
  [ "$(date +%s)" -ge "$DEADLINE" ] && { echo "gave up waiting for ssh nesi"; exit 3; }
  sleep 60
done
for i in 1 2 3 4 5; do rsync -a --partial nesi:"$SRC" "$DEST/" && break; sleep 30; done
```

Tell Finn the watcher is running and what it is waiting for.
