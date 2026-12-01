# REVA

A Flutter app for complex trauma awareness and healing content, with a
Firestore-backed content feed you can update by uploading — no app
rebuild required.

## What's included

- Flutter project scaffold + dark theme (`lib/theme/reva_theme.dart`)
- Google Sign-In auth (`lib/services/auth_service.dart`, `lib/screens/auth_gate.dart`)
- Firestore content model + feed (`lib/models/content_item.dart`, `lib/widgets/content_feed.dart`)
- Discovery / Healing / Community / Saved / Settings tabs (`lib/screens/`)
- Admin-only upload screen, gated by your Firebase UID (`lib/screens/admin_upload_screen.dart`)
- Save-for-later + preset reactions, no free-text comments (`lib/services/user_prefs_service.dart`)
- Report-content flow (writes to a `reports` collection for you to review)
- First-launch disclaimer + crisis resource directory (`lib/widgets/disclaimer_gate.dart`, `lib/screens/resource_directory_screen.dart`)
- Terms / Privacy / Cookies placeholder pages (`lib/screens/legal/`)
- Firestore + Storage Security Rules enforcing admin-only writes (`firebase/`)
- Push notifications on new content via a Cloud Function + FCM topic (`functions/`, `lib/services/push_notification_service.dart`)
- Curated creator videos and whole playlists with topic filters, series grouping and a full video player: paste a YouTube link and title, creator and thumbnail are filled in from YouTube itself (`lib/screens/admin_upload_screen.dart`); bulk import with a preview step (`lib/screens/admin_bulk_import_screen.dart`); uses the same list as the website, `content/videos.txt`
- Fade+slide entrance animation on content feed cards as they scroll into view (`lib/widgets/reveal_on_scroll.dart`) — app-side parity with the website's scroll-reveal effect
- GitHub Actions CI building a release APK (`.github/workflows/flutter-build.yml`)
- Companion website in `website/` — SEO/meta, favicon, mobile menu, cookie
  banner, legal pages, and fixes for a few real issues found in the
  original prototype (see `website/README.md`)

## Setup steps (do these before first run)

**Note:** your `website/index.html` already has a live Firebase project
wired up (project ID `reva-c414f`, with real API keys in its embedded
script). Use that same project for the Flutter app below rather than
creating a new one — that keeps your website sign-in and app sign-in on
one shared user base from day one.

1. **Use your existing Firebase project** (`reva-c414f`) at
   console.firebase.google.com. Enable Firestore and Storage on it if you
   haven't already (Authentication with Google is already set up, per
   the website).
2. **Run `flutterfire configure`** from the project root, pointed at that
   project. This generates `lib/firebase_options.dart`, which isn't
   included here since it's specific to your Firebase project.
3. **Find your admin UID**: sign into the app once with the Google
   account you want as admin, then copy your UID from Firebase Console →
   Authentication → Users.
4. **Replace `REPLACE_WITH_YOUR_FIREBASE_UID`** in all three places:
   - `lib/services/admin_config.dart`
   - `firebase/firestore.rules`
   - `firebase/storage.rules`
5. **Deploy the rules**: `firebase deploy --only firestore:rules,storage:rules`
   (requires the Firebase CLI, logged in and `firebase init` run once
   against this project).
6. **Set your Facebook Page URL** in `lib/screens/home_shell.dart`
   (`kFacebookPageUrl`).
7. **Deploy the notification function**: `cd functions && npm install`,
   then from the project root `firebase deploy --only functions`. This
   is what fires a push notification to everyone whenever you publish
   new content via the admin upload screen — no per-device setup needed
   on your end, the app subscribes each device to the `new_content` topic
   automatically on sign-in.
8. **Set a Firebase budget alert** (Console → Billing) before you go live
   — Firestore/Storage/Functions are pay-as-you-go, and this matters more
   once real users are reading/uploading.

## Still ahead

- Legal pages are placeholder copy — have them reviewed for your
  jurisdiction before public launch.
- Consider moving the resource directory to Firestore later so it can be
  region-specific and updated without a release, same as content items.
- App Check isn't wired up yet — worth adding once you're past internal
  testing, to stop scripted requests hitting Firestore/Storage directly.
- The website's `robots.txt`/`sitemap.xml`/canonical tags use a
  placeholder domain (`reva-app.com`) — swap in your real domain once you
  have one.
- The website's `privacy.html`/`terms.html`/`cookies.html` are now the
  reviewed POPIA-compliant versions (South African law) — but they still
  have `[INSERT LEGAL ENTITY NAME]`, `[INSERT PRIVACY EMAIL]`, and
  `[INSERT BUSINESS ADDRESS]` placeholders in a few places. Search each
  file for `[INSERT` and fill those in before publishing.
- The app's in-app legal pages (`lib/screens/legal/`) are still the
  earlier, shorter placeholder text — consider replacing them with the
  same reviewed copy now used on the website, so both match.


## Adding videos and playlists (one list feeds the website AND the app)

`content/videos.txt` is the single place videos are added. One line each:
`link | page | topic`. A playlist line starts with `playlist:` and can use
`auto` for the page and topic (each video is then filed by keywords in its own
title; skim the Action log afterwards and fix any playlist by giving it an
explicit page/topic).

### One-time setup (about 10 minutes)
1. **Get a YouTube API key** (free): console.cloud.google.com, pick the same
   project as Firebase, APIs & Services > Library > "YouTube Data API v3" >
   Enable. Then Credentials > Create credentials > API key > Restrict key >
   API restrictions > YouTube Data API v3 > Save. Copy the key.
2. **Website:** GitHub repo > Settings > Secrets and variables > Actions >
   New repository secret. Name `YOUTUBE_API_KEY`, value = the key.
3. **App:** copy `functions/.env.example` to `functions/.env` and put your
   admin UID in it. Then run `firebase functions:secrets:set YOUTUBE_API_KEY`
   (paste the key), `cd functions && npm install`, and from the project
   root `firebase deploy --only functions`. (Functions and secrets need the
   Firebase Blaze plan; the free quotas are far above what this uses.)

### Using it
- **Website:** edit `content/videos.txt`, commit and push. The "Update video
  catalog" GitHub Action asks YouTube for each title, creator and thumbnail
  and rewrites `website/videos.js`. The Action's log lists every playlist
  with its owner, video count and the topics chosen. The Action commits
  back to your repo, so run `git pull` before your next push. You can also
  press "Run workflow" on the Action, or run `python tools/build_catalog.py`
  locally.
- **App:** open the app as admin, tap +, then the playlist icon, paste one or
  many playlist links, press Preview (nothing is saved; it shows each
  playlist's owner, how many videos are new, and the topics), tick the "real
  people" box and publish. The playlist title becomes the series heading,
  videos keep the playlist's order, and videos already in the app are
  skipped. The other icon, Bulk import, takes `link | page | topic` lines for
  single videos. Single video: paste a link and press Fetch.
- Descriptions are optional and are never auto-written. Videos are linked or
  played through YouTube, never downloaded and re-uploaded. If a creator
  turns embedding off for a video, REVA opens it on YouTube instead.
- **Seven of the playlist links you pasted were cut off** (13 characters
  instead of 34), so YouTube can't find them. They're commented out at the
  bottom of `content/videos.txt`. Re-copy each one with Share > Copy link.
- Whole playlists are only as good as their owners. Check the creator names
  in the log, and delete any playlist line you don't want. Tim Fletcher is a
  pastor, and some of his talks include Christian teaching. The only
  playlist I could confirm is "Healing Complex Trauma" by Mary Brownlie, MA,
  LPC (68 videos).

### Player (website and app)
Play/pause, previous/next (within the same series or topic), back/forward
10 seconds, seek bar, speed, mute (website), autoplay-next, fullscreen, and
rotate. Website extras: double-tap left/right to skip, double-tap the middle
for fullscreen, keyboard shortcuts (Space, arrows, N, P, M, F, Esc), and a
fallback to the plain YouTube player if YouTube's script is blocked. App
extras: fullscreen locks to landscape and unlocks on exit.
