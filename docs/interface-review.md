# Allergy Scanner interface review

## Scanner, profile and result redesign

![Scanner home, active profile and scan result rendered in Polish with sample data](scan-design-preview.png)

| Check | Result | Evidence |
| --- | --- | --- |
| Colour, typography and product identity | PASS | The existing shield and barcode wordmark, illustrated carton and green focus frame connect the scanner to the launcher. Bundled Rubik headings sit above native body text. The backgrounds and text use solid colours. |
| Hierarchy, radius and responsive layout | PASS | The scanner leads with one large action. A secondary row opens barcode lookup. Profile restrictions wrap inside one card, and the result places matched ingredients in a divided list. Navigation spans the screen. The five main routes rendered at widths of 320, 375, 768, 1024 and 1440 logical pixels with normal and doubled text. |
| Text contrast, fields and non-colour indicators | PASS | The light and dark cases in `theme_contrast_test.dart` cover the scanner, profile, filled verdicts, history badges and field outlines. Each verdict has an icon and localized text. |
| Actions, labels, focus, validation and dialog dismissal | PASS | Material controls handle selection, keyboard focus and submission. The account, scan and navigation tests exercise form errors, password visibility, modal dismissal and tab focus. |
| Motion, hover, decorative imagery and styling | PASS | The viewfinder is a static CustomPainter excluded from accessibility semantics. Its enclosing action has a visible text label. There are no scaling hovers, glass overlays or emoji controls. Tab transition behaviour is covered by `menu_transition_test.dart`. |
| Copy, sample data and data access | PASS | The production widgets read the active profile and saved scan through the existing view model. Only the captioned preview uses sample data. No promotional claims or estimated confidence figures appear. |
| Browser landmarks, ARIA, HTML injection, and browser request lifecycle | N-A | The implementation uses native Flutter widgets, Material routes and the existing repositories. |
| Physical-device camera and accessibility services | UNVERIFIED | Verification used the Flutter widget engine. |

## Earlier registration and profile setup review

The review followed the English and Polish Flutter interface from sign-in to a saved scan. Handset renders used a 390 × 844 logical-pixel viewport. Layout checks also covered 320, 375, 768, 1024 and 1440 logical pixels, including enlarged Polish text and dark mode.

![Registration, allergen selection and home using an English test profile](interface-preview.png)

| Screen or dialog | What changed or was checked |
| --- | --- |
| Registration, sign-in and guest upgrade | Email registration is the first action. Returning users and guests have distinct actions. The email dialog has labelled fields, a password visibility control and inline errors. Apple appears on iOS. |
| Startup and recovery | Loading exposes a spoken status. Recovery retains the reason for the failure and the retry action. |
| Consent | Required declarations precede a separate guardian section. The next button names the allergen-selection step. |
| Profile setup and editing | Checkbox positions stay fixed during selection. Column count adapts to screen width and text size. The selection count updates immediately. Save stays visible and includes the last ingredient typed. |
| Ingredient matching dialog | Each candidate has a separate touch target. Cancel returns to the typed ingredient. An empty search result gives feedback. |
| Home | The two scan methods explain what each accepts. The active profile and recent scans follow the primary action. |
| Barcode and ingredient scanning | The barcode view distinguishes the camera from number entry. The ingredient view groups photo actions ahead of text review and completeness confirmation. Crop, cancel, permission and recovery paths were reviewed. |
| Results and evidence | The outcome appears first with an icon and a text label. Incomplete information, package guidance, matched ingredients and the original evidence retain distinct positions. |
| AI confirmation and incorrect-result report | The AI dialog describes what will be sent. The report field has a persistent label and reports submission failure. Both forms can be cancelled. |
| History and deletion | Search stays visible. Filters expand on demand and show how many are active. The delete dialog names the affected history. |
| Profile, export and account deletion | The profile groups its allergens together. The export preview offers Copy and Cancel. The delete action identifies local profile deletion or hosted account deletion. |

## Design checks

| Check | Result | Evidence |
| --- | --- | --- |
| Accent, gradient text and decorative effects | PASS | The green shield and barcode reuse the Android launcher's identity. The Flutter theme and wordmark use flat colours. |
| Type and hierarchy | PASS | Platform serif display headings and native sans-serif controls use separate scale and weight settings in `app_theme.dart`. |
| Body, action and status contrast | PASS | Lowest measured text contrast among the tested pairs was 5.01:1 in light mode and 5.78:1 in dark mode. Field outlines exceeded 3:1. See `theme_contrast_test.dart`. |
| Widths, padding, full-width navigation and corner radii | PASS | Forms have bounded widths, the navigation bar spans the viewport, and fields, status labels and dialogs have different radii. |
| Repeated feature cards, hover scaling, glass and emoji icons | PASS | Home has two distinct scan actions. Selection uses native controls. No decorative animations or overlay blur were added. |
| Action wording, metrics and sample data | PASS | Scan actions describe the input. Allergen and filter counts come from live selection state. Production screens contain no sample claims or testimonials. |
| Controls, overlays, keyboard dismissal and focus | PASS | Material controls and dialog routes supply focus traversal. Email supports Escape while idle and prevents dismissal during submission. Fields have a focused outline. See `account_linking_test.dart`. |
| Labels, validation, icon labels and non-colour status | PASS | Fields have labels, icon-only actions have tooltips, checked states have checkmarks, and scan outcomes pair words with icons. |
| Motion and inactive tabs | PASS | The tab transition honours disabled animation and excludes inactive tabs from focus, input and semantics. See `menu_transition_test.dart`. |
| Request handling | PASS | Screens invoke the existing view models, repositories and services. UI review used test doubles for external services. |
| HTML landmarks, ARIA, HTML injection, web-client credentials and content-image alt text | N-A | The reviewed surfaces are native Flutter widgets. The shield is decorative beside the app name. The redesign adds no web scripts, credentials or content images. |
| Product identity | PASS | The launcher shield, barcode action, profile restrictions and ingredient evidence identify this app throughout the scan flow. |
| Physical-device system surfaces | UNVERIFIED | Camera hardware, OS camera/gallery permissions, native cropper, file picker, provider sign-in and TalkBack/VoiceOver need device testing. |

Regression coverage includes `app_flow_test.dart`, `localization_test.dart`, `history_filters_test.dart`, `account_linking_test.dart`, `result_navigation_test.dart`, `startup_recovery_test.dart` and `scan_regressions_test.dart` under `test/ui`.
