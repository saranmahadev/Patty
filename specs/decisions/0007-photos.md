# 0007 Photos on weigh-ins and meals

Status: decided by the owner.

Photo attachments are allowed on weigh-ins (progress photos) and meals. Camera calorie scanning and any analysis of a photo stay excluded: a photo is a memory, not data.

How it stays private and permission-free:
- Capture goes through the system camera or gallery app (`image_picker`), so Patty declares no `CAMERA` permission. The permission check still forbids it.
- Photos are resized (long edge 1600 px), re-encoded as JPEG, which drops EXIF and location, and given a 320 px thumbnail.
- Files are encrypted at rest with AES-256-GCM using a key from the Keystore. Lists show thumbnails only.
- A photo belongs to its log: Trash hides it, restoring brings it back, and the 30-day purge or Delete all data removes the file.
- Photos travel in the ZIP backup only. JSON and CSV backups do not contain image data; CSV lists the file names.
- The database change is additive (schema 2, a new `attachment` table).
