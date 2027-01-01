# Store and site

What Google Play needs besides the app: a privacy policy linked from the app and the listing, a site to hold it, images and texts in the accepted sizes, and the health disclaimer. How to publish: `docs/store/README.md`. Patty has no network permission, so the phone's browser opens the policy; without one, the app shows the address.

- [x] STORE-1 Android copies nothing to the cloud or to a new phone, where the key would not be there to open it
- [x] STORE-2 About and the Health Connect explanation open the privacy policy, which covers every permission; the app, the site and the listing give one address
- [x] STORE-3 The site is plain files at patty.saranmahadev.in and loads nothing from other servers
- [x] STORE-4 The store images and texts fit Google Play's limits
- [x] STORE-5 About lists the licences of everything bundled, the typefaces included
- [x] STORE-6 The app, the site and the listing say that Patty is not a medical device
- [x] STORE-7 Data that cannot be opened is reported on a screen, and a damaged key is never replaced
- [x] STORE-8 The battery status is read again when the person comes back from the phone's settings
- [?] STORE-9 The policy and the battery settings open on a real phone
- [x] STORE-10 The app ID is in.saranmahadev.patty, and everything that names the app uses it
