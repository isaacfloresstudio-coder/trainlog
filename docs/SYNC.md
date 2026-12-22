# Suite sync: PC <-> phone over Wi-Fi (shared spec, v1)

One protocol for TrainLog, InkWell and TapeDeck. No cloud, no account, no third-party app. The PC app is the
host; the phone app is the client. Built first in TrainLog (Godot), copied to InkWell (Godot), then
re-implemented in TapeDeck (JUCE, C++) against the same wire format and the same test vectors.

## 1. What syncs
The **library folder**, file by file, as relative paths with `/` separators:
- TrainLog: `Documents/Logbook/...` (pages `.md`, `book.json`, `.logbook/state.json`); InkWell: `Documents/InkWell/...`;
  TapeDeck: `Documents/TapeDeck Library/...` (`book.json`, `Song NN/song.dawproj`, `Song NN/audio/*.wav`).
- **Never synced:** `.backups/`, `.sync/`, `.history/` and page-history folders (history is per device), `.pocketlog-inbox/`,
  `*.tmp`, `*.bak`, hidden OS files (`desktop.ini`, `.DS_Store`, `Thumbs.db`). Each app lists its own extra excludes
  in one constant (`SYNC_EXCLUDE`). Device-only settings (window size, UI scale, last open page) stay in `user://`
  or are excluded by key (see 5).

## 2. Identity and pairing
- `<library>/.sync/library.json`: `{"library_id": <uuid>, "device_id": <uuid>, "device_name": "PC" | "Phone"}`. Created
  on first use. `device_id` is per install (stored in `user://sync_device.json`, NOT in the library, so a copied
  folder doesn't clone a device).
- **Pairing (once):** on the PC, SETTINGS > SYNC WITH PHONE starts the host and shows a 6-digit code and the PC's
  name. On the phone, SYNC opens a screen that finds hosts on the Wi-Fi by UDP broadcast (port 47810, message
  `SUITE-SYNC?<app>`; the PC answers `SUITE-SYNC!<app>|<name>|<tcp port>|<library_id>`) and lists them; the user taps
  the PC and types the code. The phone sends `HMAC-SHA256(code, phone_nonce|pc_nonce)`; on success the PC issues a
  random 32-byte `pair_secret` stored on both sides in `user://sync_pairs.json` keyed by peer `device_id`. Later
  syncs authenticate every request with `X-Sync-Auth: HMAC-SHA256(pair_secret, method|path|body_sha256|ts)` and
  `X-Sync-Ts` (rejected if more than 5 min off). Code attempts: 5 then a new code.
- An app only pairs with the **same app** (`<app>` = `trainlog` | `inkwell` | `tapedeck`).
- **First sync of a pair** (no shared base yet) asks once, on the phone:
  - `USE THE PC'S LIBRARY ON THIS PHONE` (default when the phone library is empty or only starter books),
  - `USE THIS PHONE'S LIBRARY ON THE PC`,
  - `COMBINE BOTH` (every file is a three-way merge with an empty base, so differing files become conflicts and
    app-level merges (4) apply; TrainLog singleton books are matched by kind).
  The side that is replaced is first copied to `<library>/.backups/before-first-sync <timestamp>/`. Afterwards both
  sides adopt one `library_id`.

## 3. The sync (three-way, per file)
Each side keeps, per paired peer, the **base**: `<library>/.sync/base-<peer_device_id>.json` =
`{path: sha256}` as of the last successful sync with that peer.
1. Phone requests the PC's manifest `GET /manifest` -> `{path: {sha256, size, mtime}}` (sha cached by size+mtime in
   `.sync/hashcache.json` so audio isn't re-hashed).
2. Phone computes its own manifest and, for every path in local ∪ remote ∪ base:
   | local vs base | remote vs base | action |
   |---|---|---|
   | same | same | nothing |
   | same | changed | take remote (download) |
   | changed | same | give local (upload) |
   | changed | changed, equal to local | nothing (record base) |
   | changed | changed, different | **conflict** (4) |
   | deleted (in base, not local) | same | delete remote |
   | same | deleted | delete local |
   | deleted | changed | take remote (an edit beats a delete) |
   | changed | deleted | give local (an edit beats a delete) |
   | deleted | deleted | nothing |
3. Transfers: `GET /file?p=<path>` and `PUT /file?p=<path>` (body = bytes, header `X-Sha256`), `DELETE /file?p=<path>`.
   Every write lands in `<path>.sync-tmp` then renames over the target (atomic on both OSes). A deleted file goes to
   `<library>/.backups/sync-deleted <date>/<path>`, never straight to nothing.
4. Both sides write the new base only after every transfer succeeded (`POST /commit` with the new base map).
   An interrupted sync leaves the old base, so the next sync simply redoes it.
5. The PC app applies changes while it is open: after a sync it reloads changed books (not just the open page) and
   reopens the open page if it changed and isn't being edited. If the open page has unsaved edits, the incoming
   version is written as a conflict copy instead of overwriting.

## 4. Conflicts and app-level merges
- Default conflict rule: keep the local file and write the remote one next to it as
  `<name> (conflict <PeerName> <yyyy-mm-dd>).<ext>`; register it in the book like any page so it is visible, and show
  a notice: `2 pages changed on both. Both versions are kept: compare and delete the one you don't want.`
- **Index/metadata files are merged, not conflicted** (each app implements `merge_json(path, base, local, remote)`):
  - `book.json`: page list = union by page `id`, order from the side whose `book.json` changed (local if both),
    a page in base but missing on one side = deleted there; other fields last-changed-wins by side.
  - TrainLog `.logbook/state.json`: per top-level key three-way; device-only keys (`last_page`, `window`, UI scale)
    never synced.
  - TapeDeck `book.json`: songs union by `id`.
- **TrainLog day pages** (`Training/yyyy-mm-dd.md`) changed on both sides: line-level three-way merge (diff3). Clean
  merges are applied silently; overlapping hunks fall back to the conflict copy. This fixes the duplicated-sets bug
  (the same page is matched by path because both sides share one Training book after first sync).
- Audio files (`.wav`) are write-once and never conflict-merged; a different file at the same path is a conflict copy.

## 5. Phone UI (all apps)
- Shelf top bar on the phone: **SYNC** (shows `last synced 2 min ago` under it in the shelf footer). One tap: finds
  the paired PC (broadcast, then last known IP), syncs, shows `SYNCED: 3 up, 5 down` or the error in plain words
  (`Can't find your PC. Is TrainLog open on it and on the same Wi-Fi?`). Progress bar for big transfers (TapeDeck).
- PC: SETTINGS > SYNC WITH PHONE shows the code, paired phones (FORGET), and `Keep sync on while TrainLog is open`
  (default ON after pairing; the host listens only while the app is open). The PC library footer shows
  `phone synced 2 min ago`.
- Windows asks once to allow the app on private networks (firewall); say so on the pairing screen.

## 6. Packs stay
`.logbook` / `.inkbook` / `.tdbook` remain for backups and sharing with other people, under one word: **SEND** (shelf
top bar, next to IMPORT, sends the selected book). Pack import uses the same app-level merges (4) and conflict copies
instead of silently dropping the older text; TrainLog matches Training/Notes by kind.

## 7. Tests (shared vectors)
`tests/sync/vectors.json`: cases of (base, local, remote) manifests -> expected action list, including every row of
the table, rename = delete + add, both-deleted, edit-vs-delete, first sync in each mode. Every implementation runs
them. Plus a loopback test that runs host and client in one process on 127.0.0.1 with two temp libraries and checks
the final folders byte for byte, an interrupted-sync test, an auth-failure test, and (TrainLog) the reproduced
double-set case.
