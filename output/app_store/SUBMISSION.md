# Submitting 1.0.0 (13) to the App Store

Do not delete the expired TestFlight app from your phone. Your records live only inside it.
Install the App Store version over it.

## 1. Upload the build
1. Xcode > Settings > Accounts: sign in with your developer Apple ID (team P9UBLJTQ3X).
2. Open the archive: `open build/ios/archive/Runner.xcarchive`
3. In Organizer: Distribute App > App Store Connect > Upload.

Do not upload `build/ios/ipa/Vehicle Logbook.ipa` if it is dated June 22. That is the old build 12.

## 2. App Store Connect (appstoreconnect.apple.com)
Open the existing app record (the one TestFlight used) and fill in:

- [ ] Name, subtitle, promotional text, keywords, description, URLs, category: copy from `metadata/app_store_listing.md`
- [ ] Screenshots: `screenshots/iphone_6.9/` in the iPhone 6.9" slot, `screenshots/ipad_13/` in the iPad 13" slot
- [ ] Copyright line (year and your legal name)
- [ ] Content rights: whether the app contains third-party content
- [ ] App Privacy: privacy policy URL, then "Data Not Collected" (matches the code and your policy)
- [ ] Age rating questionnaire
- [ ] Pricing and Availability: Free, and the countries you want
- [ ] EU Digital Services Act trader status (your declaration; if you declare as a trader, your contact details are shown publicly in the EU)
- [ ] Build: select 13 once processing finishes
- [ ] App Review information: your contact details, sign-in not required, notes from the listing file
- [ ] Release: manual or automatic after approval
- [ ] Add for Review, then Submit

Export compliance is already answered in the app (`ITSAppUsesNonExemptEncryption` = false).

## Known limits
- Distances are km and volume is litres only.
- No export or backup of records.
- The iPad Stats screen stretches its cards very tall, so it is left out of the iPad screenshots.
- The icon artwork has its own rounded corners and a pale bottom edge. Check it on the store page preview.
- The website's images under `docs/assets/images/` were not reviewed or replaced.
