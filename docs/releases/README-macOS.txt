TrainLog {version} for macOS (Apple Silicon and Intel)
==================================================

Install it
  1. Double-click the zip you downloaded to unzip it (your Downloads folder usually does this
     for you). You get TrainLog.app (plus this README and the licence files).
  2. Drag TrainLog.app into your Applications folder.

The first time you open it (once only)
  macOS only opens apps it can check with Apple, so the first time needs a few extra clicks.

  1. Double-click TrainLog in Applications. macOS says it can't check TrainLog for malicious
     software, or that "TrainLog" can't be opened / "TrainLog" Not Opened.
     Click Done (or OK). Don't click Move to Trash.
  2. Open System Settings (the Apple menu, top left > System Settings).
  3. Click Privacy & Security in the sidebar.
  4. Scroll down to the Security section. It says "TrainLog" was blocked to protect your Mac
     (or "TrainLog" was blocked from use because it is not from an identified developer).
  5. Click Open Anyway.
  6. Confirm: click Open Anyway (or Open) again, and type your Mac's password or use Touch ID.

  TrainLog opens. From then on it opens normally, like any other app.

  Why: TrainLog is free and open source, and it isn't signed with a paid Apple developer
  certificate, so macOS can't check who made it. You can read all of its code at the source
  link below.

  If macOS ever says TrainLog "is damaged and can't be opened", open Terminal and run this once,
  then open TrainLog again:

    xattr -dr com.apple.quarantine /Applications/TrainLog.app

Your files
  Your workouts are saved as plain text files in Documents/Logbook (in Finder: Documents >
  Logbook). The first time, macOS may ask to allow TrainLog to access files in your Documents
  folder: click Allow. You can choose another folder from the shelf (SWITCH LIBRARY).

Sync with your phone
  SETTINGS > SYNC WITH PHONE pairs TrainLog on your phone with this Mac over your own Wi-Fi.
  macOS may ask to let TrainLog find devices on your local network or accept incoming
  connections: allow it.

Updating
  Quit TrainLog, then drag the new TrainLog.app into Applications and choose Replace. Your files
  are kept separately and stay put. You may need to do the Open Anyway steps once more.
  Turn on update checks in Settings > ABOUT > UPDATES to be told about the next version.

Privacy
  No accounts or tracking. The only internet use is the optional update check (it asks GitHub
  for the latest version number); SYNC WITH PHONE stays on your own Wi-Fi.

Licence
  Free and open source: MIT (see LICENSE.txt)
  Third-party software and fonts: THIRD_PARTY_NOTICES.txt

Source code  https://github.com/isaacfloresstudio-coder/trainlog
Website      https://isaacflores.studio
