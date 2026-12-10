# Backup, export and deletion

Purpose: the user owns the data. They can take all of it out, put it back on a fresh install, and delete it. Boards: `design/DataBackup.dc.html`.

Format: a JSON envelope `{format: "patty-backup", version, schemaVersion, createdAt, data, settings, sha256}`. `data` holds one array of rows per table. The checksum is SHA-256 of the canonical JSON of `data` and `settings`. A ZIP bundles `backup.json`, `csv/*.csv` and a short README. A passphrase wraps the JSON in AES-256-GCM with a PBKDF2 key.

- [x] BAK-1 Export gives JSON with format, schema version, a timestamp, every table and a checksum
- [x] BAK-2 Restore into an empty database gives back identical rows for every table, including workout sets, recipes and habit days
- [x] BAK-3 Restore replaces what was there; it is all-or-nothing, so a failure leaves the existing data untouched
- [x] BAK-4 A tampered file fails the checksum before any change is made
- [x] BAK-5 A file that is not a Patty backup, or is damaged JSON, is rejected with a clear reason
- [x] BAK-6 A backup from a newer schema version is refused; an older one is accepted
- [x] BAK-7 The settings travel in the backup and are returned on restore
- [x] BAK-8 Every database table is in the backup (a new table fails a test until it is added)
- [x] BAK-9 A passphrase backup cannot be read without the passphrase, and the wrong one is reported as wrong
- [x] BAK-10 CSV export gives one file per tracker with local date and time, and text cells that could run as spreadsheet formulas are neutralised
- [x] BAK-11 ZIP export holds backup.json, csv files and a README; restoring from the ZIP works
- [x] BAK-12 Delete all data empties every table and resets settings, then the built-in foods and exercises return
- [x] BAK-13 The Backup screen exports and restores through a file seam, and restore asks before replacing data
- [x] BAK-14 The Trash screen lists deleted logs and can restore one, delete it forever, or empty the trash
- [x] BAK-15 Delete all data asks for confirmation and states it cannot be undone
- [?] BAK-16 Sharing a file and picking one work on a real device (needs a phone)
