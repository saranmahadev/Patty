# Data layer

Purpose: store every log safely, on the device, encrypted.

- [x] DATA-1 Each tracker log is created and read back with its detail
- [x] DATA-2 Invalid input is rejected (non-positive amounts, scale 1-5, blank food name)
- [x] DATA-3 A log keeps the day and offset it was made in
- [x] DATA-4 `watchDay` streams only that day's live logs
- [x] DATA-5 Editing sets `editedAt` and updates the detail
- [x] DATA-6 Trash: soft delete, restore, purge after 30 days
- [x] DATA-7 Workout sets round-trip in order and are replaced on edit
- [x] DATA-8 Backdating moves the local day
- [x] DATA-9 Deleting a log removes its detail (cascade)
- [x] DATA-10 Active days list the trackers used per day
- [x] SEC-1 The database file cannot be read without the key
- [x] SEC-2 A wrong key fails to open
- [x] SEC-3 The right key reopens the data
- [x] SEC-4 The key store creates a key once, keeps it, and keys are unique
- [x] SET-1 Settings defaults match the spec; reminders are off
- [x] SET-2 Settings persist and reload
- [x] SET-3 A damaged settings file falls back to defaults
- [x] SET-4 The dashboard keeps at least one metric; grace days are clamped
- [x] SET-5 Reset restores defaults
- [x] UNIT-1 Metric and imperial conversions round-trip
- [x] UNIT-2 Text helpers format water, weight and durations
- [x] PRIV-1 The internet permission is forbidden
- [x] PRIV-2 Allowed permissions pass
- [x] PRIV-3 The app manifest declares no forbidden permission
