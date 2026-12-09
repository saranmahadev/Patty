# App lock

Purpose: keep the data private on a shared or lost phone. Optional, off by default. Boards: `design/AppLock.dc.html`.

The PIN is never stored. A random salt and a PBKDF2 hash are kept in the Keystore-backed secret store. Biometrics sit behind a seam so tests use a fake.

- [x] LOCK-1 A PIN of 4 to 8 digits can be set; shorter, longer or non-digit PINs are refused
- [x] LOCK-2 The stored value is a salted hash, never the PIN, and two users with one PIN get different hashes
- [x] LOCK-3 The right PIN unlocks and the wrong one does not
- [x] LOCK-4 Five wrong PINs start a growing wait (30 s, then doubling, capped at 15 min); a right PIN after the wait resets it
- [x] LOCK-5 With the lock on the app opens locked; with it off it opens straight in
- [x] LOCK-6 Going to the background for longer than the chosen delay locks again; a short trip does not
- [x] LOCK-7 Biometrics can be enabled only when the device supports them, and failing them falls back to the PIN
- [x] LOCK-8 Turning the lock off or changing the PIN needs the current PIN
- [x] LOCK-9 The lock screen shows no health data
- [?] LOCK-10 Real fingerprint or face unlock works on a device (needs a phone)
