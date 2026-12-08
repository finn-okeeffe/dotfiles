---
name: play-music
description: Play, pause, skip, change or stop music on Finn's Windows PC (SCANBK24) from WSL, using his own Jellyfin library in the Supersonic app or YouTube in his Brave YouTube app, always through the Windows default audio device (normally his ACCENTUM headphones), never the laptop speakers. Use when asked, directly or through the desk pet, to play some music, a genre, mood, mix, artist, album, song or playlist, or to pause, resume, skip, replace or stop what is playing.
---

# Play music on Finn's Windows PC

Run everything from WSL. Scripts are in `scripts/` next to this file; call them by full path. Both apps are already set up and signed in, so there is nothing to install.

## Rules

1. **Sound must come from the Windows default output device**, which is normally the ACCENTUM headphones. It must never come from the laptop speakers (Finn may be in an office). After starting anything, run `scripts/winps.sh audio-levels.ps1` and confirm that the line marked `DEFAULT` shows `Sound YES` and no other device does. If another device has sound, pause it at once and fix the output setting (see below) before trying again.
2. **Play one thing at a time.** Before starting something, pause or close what is already playing. When Finn asks to replace the music, stop the old source, not just start a new one.
3. **Leave Finn's own windows alone.** Close only the YouTube windows `youtube.ps1` opened. Put back any window you restore or minimise.
4. **Check, then report.** Say what is playing (track or video title), where it is playing (Supersonic or the YouTube app), and that the check showed sound on the default device. If anything could not be done, say so.

## See what is playing

```sh
scripts/winps.sh --ps5 media-sessions.ps1   # apps using Windows media controls, with status and title
scripts/winps.sh audio-levels.ps1           # which output devices have sound right now
```

`media-sessions.ps1` also pauses, plays or skips by app name: `-Action Pause|Play|TogglePlayPause|Stop|Next|Previous -App supersonic|brave|librewolf`. Without `-App` the action applies to every session, which is the quickest way to stop all music. It needs `--ps5` (Windows PowerShell 5.1, for WinRT).

## Choose a source

- **Finn's library (Supersonic)**: for artists, albums, songs or playlists he owns, and for a vague request such as "some good music". His playlists are "Oshi" (32 favourite tracks), "Work music" (6 chill tracks for concentrating) and "The Classical Collection" (542 tracks); shuffling Oshi suits a vague request.
- **YouTube**: for a genre, mood or mix that is not in his library (for example funk or kawaii future bass), or when he asks for YouTube.

## Supersonic (Finn's Jellyfin library)

Use `scripts/supersonic.sh`. Supersonic must already be running; check with `media-sessions.ps1` or `"/mnt/c/Program Files/PowerShell/7/pwsh.exe" -NoProfile -Command 'Get-Process Supersonic'`. If it isn't, start it with `pwsh.exe -NoProfile -Command 'Start-Process "C:\Program Files\Supersonic\Supersonic.exe"'` and wait about 10 seconds.

```sh
scripts/supersonic.sh -search-playlist "e"             # list playlists (JSON); an empty query returns nothing
scripts/supersonic.sh -search-album "PHANTOMIME"        # albums by album name (JSON)
scripts/supersonic.sh -search-track "DONMAI"            # tracks by track name (JSON)
scripts/supersonic.sh play-playlist <id> -shuffle       # replaces the queue and plays
scripts/supersonic.sh play-album <id> [-shuffle] [-first-track N]
scripts/supersonic.sh play-track <id>
scripts/supersonic.sh -play | -pause | -play-pause | -next | -previous | -stop
scripts/supersonic.sh -current-track                    # JSON of the current track
scripts/supersonic.sh -volume 60                        # 0-100
```

- Searches match album or track names only, not artist names. For an artist, search for album or track titles you know, or ask Finn.
- The `play-*` commands read the ID from stdin when no terminal is attached, which `supersonic.sh` handles. Running `Supersonic.exe -play-playlist-by-id <id>` directly does nothing.
- `-current-track` doesn't say whether playback is paused; use `media-sessions.ps1` for that.

### If Supersonic plays through the wrong device

Its output device is `AudioDeviceName` in `%APPDATA%\supersonic\config.toml` (`/mnt/c/Users/FinnO'Keeffe/AppData/Roaming/supersonic/config.toml`), and it should be `'auto'`, which follows the Windows default device. On 2026-12-09 it named the ACCENTUM headphones by ID and still played through the speakers. Supersonic rewrites this file when it quits, so:

1. Pause (`scripts/supersonic.sh -pause`).
2. Close Supersonic by sending `WM_CLOSE` to its window. It quits rather than going to the tray, because `CloseToSystemTray = false`. Wait for the process to exit.
3. Set `AudioDeviceName = 'auto'`, keeping a copy of the old file.
4. Start Supersonic again, resume, and check `audio-levels.ps1`.

## YouTube (Brave YouTube app)

Don't open YouTube links with `Start-Process <url>`: Finn's default browser is LibreWolf, which blocks autoplay and leaves a silent tab behind. Use Finn's Brave YouTube app (signed in) through `youtube.ps1`.

```sh
uv run --no-project python -I scripts/youtube-search.py "kawaii future bass mix" 8
# prints: video ID <tab> length <tab> channel <tab> title

scripts/winps.sh youtube.ps1 -Video <id or URL>                    # open and play in a new app window
scripts/winps.sh youtube.ps1 -Video <id or URL> -ReplacePrevious   # also close the windows it opened before
scripts/winps.sh youtube.ps1 -Video <id or URL> -StayInFront       # leave the window in front once playing
scripts/winps.sh youtube.ps1 -Close                                # close every window it opened
scripts/winps.sh youtube.ps1 -List                                 # Brave windows, marking the ones it opened
```

- **Pause all other music first** (`media-sessions.ps1 -Action Pause`, or with `-App`). `youtube.ps1` decides the video has started when the default device has sound, so other music would fool it.
- Chromium won't start a video in a covered or minimised window, so `youtube.ps1` keeps the new window in front (showing it again if Finn minimises it) until there is sound, for up to 30 seconds. It then minimises the window and gives focus back to the window Finn was using; the music keeps playing. If it warns that there was no sound, check `media-sessions.ps1` to see whether Brave reports `Playing`.
- For a single song "and similar songs from there", open it as a YouTube Mix: `https://www.youtube.com/watch?v=<id>&list=RD<id>`. YouTube picks the songs that follow.
- For a long mix, pick one from a real channel that matches the request; avoid live streams unless asked.
- When Finn describes a specific upload (a channel, a thumbnail), check the thumbnail before playing: download `https://i.ytimg.com/vi/<id>/hqdefault.jpg` to the scratchpad and view it.
- To pause or resume YouTube without closing it, use `media-sessions.ps1 -Action Pause -App brave`.
- Once, closing one YouTube app window quit Brave altogether; a later close didn't. After closing windows, check with `-List` that Finn's other Brave windows are still there and mention it if they are not.

## Notes

- `winps.sh` copies a script to `%LOCALAPPDATA%\Temp\play-music-skill` and runs it there with PowerShell 7 (or 5.1 with `--ps5`). Running a `.ps1` straight from a `\\wsl.localhost` path can hang on a security prompt.
- `pwsh.exe` may not be on the agent shell's PATH; use `"/mnt/c/Program Files/PowerShell/7/pwsh.exe"`.
- Requests often arrive from the desk pet coordinator thread ("From Finn (via the desk pet): ..."). Answer that thread with a short report.
