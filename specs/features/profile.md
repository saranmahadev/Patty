# Profile, onboarding identity and grouped Settings

Approved design: `specs/design/proposals/2026-12-trackers-habits-settings.html` (onboarding, profile card, Edit profile, Settings groups). Name and date of birth are required in onboarding; the photo is optional.

## Profile data
- [x] PRO-1 Settings keep a first name (trimmed, 1 to 40 characters) and a profile photo flag; both travel in backups and are cleared by Delete all data.
- [x] PRO-2 Age is whole years on a given day (birthday not yet reached means one less); a birth date is valid only as yyyy-mm-dd, a real calendar day, after 1900 and before today.
- [x] PRO-3 The profile photo is stored encrypted under one reserved id, resized like other photos, never swept as a stray file, included in the ZIP backup and put back by a restore; removing it deletes the file.
- [x] PRO-4 With no photo the avatar shows the name's first letter.

## Onboarding
- [x] ONB-22 About you is step 2 of 9 and asks for a first name and a date of birth (both required) and an optional photo; Continue stays disabled until both are valid.
- [x] ONB-23 The date of birth is chosen with three pickers (day, month, year), never typed.
- [x] ONB-24 Your body (units, height, weight) follows About you; the steps are Welcome, About you, Your body, Your aim, What to track, Targets, Starter pack, Reminders, Ready.
- [x] ONB-25 Finish saves the name, date of birth and photo with the other answers; nothing is saved before Finish, and a photo chosen earlier is kept only in memory.
- [x] ONB-26 Setting up again starts with the saved name, date of birth and photo filled in.

## Settings
- [x] SET-1 Settings opens with a profile card: photo or initial, name, age, height, weight and BMI where known; it opens Edit profile.
- [x] SET-2 Edit profile changes the photo (take a photo, choose from gallery, remove), the name, the date of birth (three pickers) and the height; invalid values are refused.
- [x] SET-3 Rows are grouped under Tracking, Appearance, Privacy and security, Data, Connections and Setup and about, each row with an icon and its current value.
- [x] SET-4 Appearance is two icon rows: Theme with an inline Auto | Light | Dark control and Imperial units with a switch; both apply at once and every target is at least 48 px.
- [x] SET-5 Reminders shows how many are on; Health Connect appears under Connections.

## Today
- [x] TDY-1 The Today eyebrow greets by time of day and name ("Good morning, Sam", morning before 12, afternoon before 18, then evening); with no name it reads "Today".
- [?] PRO-5 The profile card, Edit profile, onboarding and Settings match the approved design on a phone, in light and dark.
