# FitForge design system

The app uses the requested high-energy dark palette: deep purple-black `#12091F`, neon purple `#B026FF`, and aqua mint `#00F0C8`, with a cool light theme for users who choose it. Manrope provides the display hierarchy; Inter provides body text, labels, inputs, and navigation. Explicit static instances of the bundled variable fonts provide Inter 400/500/600/700 and Manrope 600/700/800, registered with their actual weights. Headings use 700/800, large figures use 800, field values and labels use 600/700, and supporting text uses 400. Rendering does not require a font-network request. Their SIL Open Font Licenses are in `assets/fonts/`.

## Layout

`AppLayout` centralizes content width and gutters. `AppPage` gives feature routes a consistent title, contextual description, actions, safe areas, and bounded reading width. Text remains responsive to the operating system's text scale. Content scrolls instead of relying on fixed screen heights. `AdaptivePanels` wraps cards according to available width.

On phones, shared page titles and descriptions use the full content width. Actions wrap below the heading rather than competing for half the row. Descriptions explain what the screen lets you do. Shared metric tiles separate a muted label, prominent number, unit, and supporting note; profile estimates, progress, health, and nutrition use this treatment.

The training profile has a compact four-stage progress header and a persistent bottom action area. Basics and training fields are grouped into titled panels. Readiness uses distinct answer cards and separately labelled optional permissions. Review presents the chosen schedule, readiness status, profile facts, energy estimates, and heart-rate zones as separate visual groups. Estimate and permission states remain tied to the entered values and consent choices.

`AppShell` uses bottom navigation on phones, a navigation rail on tablets, and a persistent sidebar on wide screens. The landing page and authentication layouts switch from stacked content to split compositions when there is enough room. Authentication forms scroll with the keyboard and support autofill and password visibility controls.

The shared theme covers cards, fields, chips, lists, navigation, dialogs, bottom sheets, progress indicators, and buttons. Existing data, consent, safety checks, and account actions remain connected to their original services. Dashboard empty states do not fabricate activity.

## Plans and exercises

The bundled exercise reference catalogue contains 861 normalized public-domain records with source attribution and instructions. They are explicitly marked as reference material without qualified human movement review; no technique animations are claimed as approved. Plan creation works offline with a deterministic template and does not spend AI quota. Optional Gemini plan generation is available when the user enables AI consent.

## Assets

Studio photography: `assets/images/training-studio.jpg`, retrieved from [Unsplash Images](https://images.unsplash.com/photo-1534438327276-14e5300c3a48). See the [Unsplash license](https://unsplash.com/license). Font license files are bundled with the font assets.

## AI and free usage

Every model request uses `AiConfig.model` (`gemini-3.5-flash-lite`). Firebase AI Logic's Gemini Developer API integration is retained. There are no older model fallbacks, Remote Config model overrides, extra AI proxy Functions, or Gemini API keys in the client.

Google lists this model's standard input and output as free on eligible free-tier projects. Firebase AI Logic itself is free; Gemini API usage is free-tier eligible when the Firebase project is on Spark without linked billing. Linking billing switches Gemini usage to pay-as-you-go. App settings cannot enforce or establish the cloud project's billing tier.

Quotas apply per project and model, rather than per key. An AI Studio key for the same project does not add quota. Exact active request/day, request/minute, and token limits must be checked in the project's authenticated AI Studio quota page. The supplied key was not saved, embedded, or used for a billable test. Cloud billing was not changed.

Sources checked on 2026-10-20: [Firebase pricing](https://firebase.google.com/docs/ai-logic/pricing), [Gemini pricing](https://ai.google.dev/gemini-api/docs/pricing), and [Gemini rate limits](https://ai.google.dev/gemini-api/docs/rate-limits).

## Review

`test/design/responsive_screens_test.dart` exercises 21 routes at phone, tablet, and desktop widths, plus enlarged text, dark mode, authentication validation, navigation, and populated progress/session states. Optional PNG previews are generated from the actual Flutter widgets with bundled fonts:

```powershell
flutter test test/design/responsive_screens_test.dart --dart-define=DESIGN_PREVIEWS=true
```

Images are written to `build/design-previews/`. Firebase-authenticated runtime and on-device flows need separate validation; widget fixtures exist only in tests.
