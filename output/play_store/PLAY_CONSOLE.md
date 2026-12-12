# Play Console steps

## 1. Create the upload key and the bundle (your terminal)

    bash tools/create_upload_keystore.sh
    flutter build appbundle --release

Upload `build/app/outputs/bundle/release/app-release.aab`.
Back up `~/keys/vehicle-logbook-upload.jks` and its password.

## 2. Create the app
Home > Create app: name "Vehicle Logbook", English, App, Free.
You accept the declarations yourself. Keep Play App Signing on.

## 3. Internal testing
Test and release > Testing > Internal testing: upload the bundle, add your own
address, install on a real phone and try it (including CSV import).

## 4. App content and store listing

| Form | Answer |
|---|---|
| Privacy policy | https://siddhuv.com/petrol_log/privacy.html |
| App access | All functionality available without special access |
| Ads | No ads |
| Content rating | Utility app; no violence, user content or sharing |
| Target audience | 18 and over |
| Data safety | No data collected, no data shared |
| Advertising ID | Not used |
| Government / financial / health | None |

Store listing text and graphics: `listing.md` in this folder.

## 5. Closed test (required for your account)
Testing > Closed testing: same bundle, choose countries, add at least 12 testers
by Google account email, send them the opt-in link. They must stay opted in for
14 days in a row. Invite a few extra in case some drop out. Note their feedback;
the production application asks about it.

## 6. Apply for production
Dashboard > Apply for production, then create the production release.

## Also
- Declare your trader status before February 2027 (Home page banner).
- Every new upload needs a higher build number: `version:` in pubspec.yaml.
