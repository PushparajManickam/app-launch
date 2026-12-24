# Store rules used by AppLaunch

Checked on 24 December 2026. Check the source before you rely on a value.

## Google Play

| Rule | Value | Source |
| --- | --- | --- |
| App icon | 512 × 512, 32-bit PNG, up to 1024 KB | [Preview assets](https://support.google.com/googleplay/android-developer/answer/9866151) |
| Feature graphic | 1024 × 500, JPEG or 24-bit PNG, no alpha | same |
| Phone screenshots | 2 to 8, 320 to 3840 px a side, long side up to 2.3 times the short side, 8 MB, no alpha | same |
| Target API | 36 for new apps and updates since 31 August 2026 | [Target API](https://support.google.com/googleplay/android-developer/answer/11926878) |
| Closed test | 12 testers for 14 days in a row, for personal accounts created after 13 November 2023 | [Testing](https://support.google.com/googleplay/android-developer/answer/14151465) |
| Text limits | Name 30, short description 80, full description 4000 | [App setup](https://support.google.com/googleplay/android-developer/answer/9859152) |

## App Store

| Rule | Value | Source |
| --- | --- | --- |
| iPhone 6.9" | 1260 × 2736, 1290 × 2796 or 1320 × 2868 | [Screenshots](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) |
| iPhone 6.5" | 1284 × 2778 or 1242 × 2688, needed without 6.9" | same |
| iPad 13" | 2064 × 2752 or 2048 × 2732, needed if the app runs on iPad | same |
| Screenshot files | 1 to 10 per size, PNG or JPEG, no alpha | same |
| SDK | Xcode 26 with the iOS 26 SDK since 28 April 2026 | [Requirements](https://developer.apple.com/news/upcoming-requirements/) |
| Minimum system | iOS 13 since 9 September 2026 | same |
| Name, subtitle | 30 characters each | [App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/) |
| Promo, description, keywords | 170, 4000 characters, 100 bytes | [Version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/) |

The App Store icon rule (1024 × 1024 PNG without transparency) and the
checklist steps that name no source above come from general release practice
and were not re-checked against a store page on that date.
