# Photos

Purpose: attach a progress photo to a weigh-in and a photo to a meal, privately and without a camera permission. Decision: `decisions/0007-photos.md`. Boards: `design/Body.dc.html`, `design/Nutrition.dc.html`.

## Criteria

- [x] PHO-1 Schema 2 adds the `attachment` table without touching existing data; a version 1 database upgrades in place
- [x] PHO-2 A photo is resized to at most 1600 px on its long edge, a thumbnail to at most 320 px, both as JPEG with EXIF and location removed
- [x] PHO-3 Photo files are encrypted on disk: the stored bytes are not an image, they round-trip with the right key, and fail with a wrong one
- [x] PHO-4 A photo can be added to a weight log or a meal, and to nothing else; at most four per log
- [x] PHO-5 A photo can be removed from its log
- [x] PHO-6 Trash hides a log's photos and restoring the log brings them back; deleting the log for good removes the rows and the files
- [x] PHO-7 Progress photos list the latest weigh-ins that have photos, newest first, each with its date and weight
- [x] PHO-8 The weigh-in sheet has "Add photo" (camera or gallery); the photo is attached when the weight is saved
- [x] PHO-9 The Body screen shows a strip of progress photos; tapping one opens it full size with its date and weight
- [x] PHO-10 Compare shows two chosen progress photos side by side with their dates and weights, and no verdict
- [x] PHO-11 Add food has "Add photo", and the diary row shows the meal's thumbnail
- [x] PHO-12 Lists and strips load thumbnails only, never full-size photos
- [x] PHO-13 The ZIP backup contains the photos and restoring it brings them back; JSON and encrypted JSON backups carry no photos and say so; a backup from before photos existed still restores
- [x] PHO-14 CSV export lists each photo's date, tracker and file name
- [x] PHO-15 Delete all data removes every photo file
- [x] PHO-16 Files with no matching row are swept at start
- [x] PHO-17 Photos add no network or camera permission
- [?] PHO-18 The system camera and gallery return a usable image on a phone (needs a device)
