# RingBuddy health app comparison and UX improvement sweep

Reviewed October 21, 2026.

RingBuddy should open on the information people came to check: sleep, heart rate and movement. Connection status belongs in a compact device control; readiness and suggestions belong in a predictable place that leaves room for readings. The first implementation follows this structure and addresses shared chart, motion and accessibility issues. The remaining acceptance work covers populated dashboards, phone performance and physical ring states.

## What the other apps do

The comparison below describes documented product behavior. The RingBuddy choices are design decisions informed by those patterns; the competitors do not all use the same layout.

| App | How it organizes health and fitness | How it handles the device | What RingBuddy should adopt |
| --- | --- | --- | --- |
| Samsung Health | Home favorites can be added, removed and reordered. Categories group trackers rather than forcing every metric into the same feed. | Galaxy Ring battery status is available at the top of Galaxy Wearable. | Let people prioritize readings and give ring controls a separate destination. |
| Google Health and Fitbit | The current Google Health app offers editable Today metrics and an expanded view. For paired Fitbit or Pixel Watch users, Today, Fitness, Sleep and Health organize the deeper information. | Connections at the top opens device management. | Make readings immediately accessible, use a compact device entry, and offer dashboard customization. |
| Oura | Today has customizable metric shortcuts and timely updates; Vitals groups detailed metrics; My Health addresses longer trends. | The battery icon in the upper-right opens device information and controls. | Keep a stable place for metrics and a small ring shortcut. Timely guidance can be useful without occupying the first screen. |
| Ultrahuman | Recovery has a summary and contributor details. Movement shows steps, active hours and inactive time, with an hourly breakdown after tapping through. Sleep has its own index and contributors. | The explainers establish the metric hierarchy; they do not establish exact current device-control placement. | Let a person move from a summary to its evidence. Keep movement and workout access visible instead of making recovery the only headline. |

Sources: [Samsung tracker customization](https://www.samsung.com/us/support/answer/ANS10001351/), [Samsung ring battery controls](https://www.samsung.com/us/support/answer/ANS10003281/), [Google Health navigation and customization](https://support.google.com/googlehealth/answer/14237011?hl=en), [Google Health redesign](https://support.google.com/googlehealth/answer/17068213?hl=en), [Oura app navigation](https://support.ouraring.com/hc/en-us/articles/360058599753-How-to-Use-the-Oura-App), [Ultrahuman recovery](https://www.ultrahuman.com/science/explainers/recovery-score/), [Ultrahuman movement](https://www.ultrahuman.com/science/explainers/movement-index/), [Ultrahuman sleep](https://www.ultrahuman.com/science/explainers/sleep-index/).

Google's current documentation reflects the Google Health redesign, rather than the older Google Fit or Fitbit navigation. These pages describe the products; this review did not run all four competitors on physical devices or measure their animation performance.

## Navigation and information placement

| Destination | Purpose | Main content |
| --- | --- | --- |
| Today | Check what the ring recorded | Sleep, latest recorded heart rate, resting rate when available, activity, available body readings, workout access |
| Trends | Understand change over time | Weekly review, chart ranges, metric histories, journal context and associations |
| Guidance | Decide what to do next | Readiness, one actionable suggestion, sleep plan, habits and experiments |
| Ring | Manage the hardware and app | Connection, battery, sync details, sensor settings, live measurements and preferences |

The primary cards stay in a saved order. Narrow widths and larger text use one column; ordinary phone widths use two cards and then one full-width card; larger windows use three columns. The editor can hide the secondary body readings. Sleep, heart rate and activity remain available even when a particular stream has no readings.

## Implemented improvements

### Today

- Removed the standing connected card. A healthy connection takes no content space; device access and reported battery remain in the header.
- Moved readiness and suggestions to Guidance.
- Replaced the large greeting header with a compact Today bar.
- Added locally saved ordering for sleep, heart rate and activity, plus a body-readings visibility control.
- Added the latest recorded heart rate and its time, alongside the overnight resting rate when available. It is labeled as a recorded reading, not a live stream.
- Added available skin temperature, vendor HRV, oxygen ranges and vendor stress below the primary readings. Unavailable streams do not create extra empty cards.
- Added direct workout access, which becomes Return to workout while a workout is active.
- Kept saved readings visible during sync. Progress and sync attention use a small row with access to details.
- Made the date follow the existing day clock so a screen left open past midnight can follow the new day.

### Guidance and Trends

- Added Guidance as a fourth persistent tab. Its readiness card opens the existing contributor breakdown.
- Preserved the suggestion's one main action and its explanation, snooze and hide options.
- Put sleep planning, habits, caffeine, experiments and recovery signals together.
- Replaced duplicated routine links on Ring with one Guidance entry.
- Moved journal entry below the trend charts. The journal remains accessible when no history exists.

### Motion and interaction

- Readable content no longer starts invisible inside the shared entrance animation. A small settling movement remains.
- Reduced shared chart and score draw duration from 900 to 650 milliseconds, page transition duration from 380 to 280 milliseconds, and sleep-chart reveal duration from 1100 to 650 milliseconds.
- Made the score transition, sleep-chart selection change and sync label change respect reduced motion.
- Stopped sync pulses under reduced motion and idle measurement pulses when no live heart rate is present. Ring model animation responds when the motion preference changes.
- Fixed live vitals using a single-ticker mixin for two independent animation controllers.
- Reset line-chart selections when the series range or length changes, activity selections when the day or bucket span changes, and sleep selections when the session changes.
- Cleared chart selection after cancelled drags and guarded zero-width chart interaction.
- Allowed chart selection labels to grow with text size instead of clipping inside a fixed-height line.
- Marked primary health cards, readiness and ordinary setting links as buttons for accessibility.

## Second consistency pass

The follow-up pass aligns the shared UI and makes feature entry points behave as their labels promise.

- Added one loading and retry treatment across Today, Sleep, Heart rate, Activity, Trends, recovery, training, score breakdowns, routine pages and diagnostic observations. A pending read no longer masquerades as an empty record. Saved content remains readable when a refresh fails.
- Aligned Sleep plan, Personal experiments, score breakdowns and Ring diagnostics with the detail-screen header and gutters. Habits keeps its tabs and uses the same content padding.
- Body readings on Today now open the selected HRV, oxygen, temperature or stress detail, with the selected date preserved. Single recorded samples remain discoverable even when there are too few to draw a chart.
- Put movement planning in Guidance and reused the same controls in an Activity sheet, reached below the readings. Rest mode, chosen goals and suggested goals follow the same wording and persistence path.
- Made caffeine suggestions open the Caffeine tab directly. Trends calls its tags Day context, distinguishing them from the timed journal in Habits.
- Replaced internal journal enum names with readable labels, formatted timestamps and appropriate units. Added Undo after journal deletion and clear save-failure feedback. Saving is guarded against repeated taps.
- Made caffeine sliders update locally while dragging and save once on release. Step-goal validation explains the permitted range instead of ignoring invalid input.
- Standardized sleep-plan and sleep-editor clock labels. Large measurements wrap when necessary; stat grids use fewer columns at narrower widths and larger text sizes.
- Added accessible move menus and Cancel to the Today layout editor. Movement setting values align at the trailing edge.
- Gave both live measurement types consistent start, cancel and retry labels, guarded repeated starts, and stopped a start that finishes after leaving the screen.
- Moved text-controller ownership into the goal and journal dialog widgets so dismissal animations cannot outlive their controllers.

Native inspection covered Guidance, the Habits tabs, the journal editor, Sleep plan, Activity, the movement-goal sheet and the layout move menu. Moving a card and cancelling returned to the saved order. The journal editor was closed without creating a record. An out-of-range step goal displayed validation; cancelling returned to the unchanged 8,000-step goal with no runtime exception after the dialog lifecycle fix. The native build and static analysis pass. Populated phone layouts and physical sensor behavior remain part of release acceptance.

## Health data presentation rules

The UI sweep leaves the scoring and protocol algorithms intact. HRV and stress on Today remain ring-reported indices. Oxygen is presented as the range reported across hourly records. Skin temperature is labeled as skin temperature. Missing readings stay missing; a dash does not become a measured zero. Readiness retains its existing availability and contributor rules.

These distinctions matter when borrowing ideas from Oura or Ultrahuman. Their presentation patterns are useful, but their hardware, definitions and proprietary scores are not interchangeable with the COLMI R09.

## Acceptance and remaining improvements

### Before shipping this sweep

| Area | Acceptance check | Current status |
| --- | --- | --- |
| Build and analysis | Static analysis is clean and the desktop app builds. | Checked during implementation; final command results are reported in chat. |
| Desktop navigation | Today, Guidance and customization render and are reachable. | Inspected in the native app with an unpaired profile, including routine pages, Activity and layout menus. |
| Populated Today | Read long sleep durations, five-digit step counts and heart rate timestamps at 320, 360, 390 and 430 logical pixels. Confirm no clipped figures. | Requires populated visual acceptance. |
| Saved layout | Reorder, save, reopen and relaunch; confirm the order and body toggle persist. Confirm closing the editor without saving changes nothing. | Body visibility persisted across relaunch; menu ordering and cancellation were checked. Drag gesture and reordered-layout relaunch acceptance remain. |
| Text and accessibility | Check both themes, 100 to 200 percent text size, screen-reader names, focus order and all four tab labels. | Primary card button roles confirmed in the native accessibility tree. Large-text and phone acceptance remain. |
| Ring states | Check connected, reconnecting, paused, low battery, sync error, partial sync and successful sync. Saved data must remain usable. | Requires a paired ring. |
| Charts | Scrub, change dates, change the trend window and cancel drags. The selection must not display a previous day or crash. | Shared state handling corrected; populated interaction acceptance remains. |
| Live measurements | Open both measurement sections, start, cancel and leave the screen; verify no sensor remains running. | Ticker issue corrected; exact-ring measurement acceptance remains. |
| Workouts | Open from Today, record, leave and return, then finish and classify. | Direct entry implemented; physical-session acceptance remains. |
| Android performance | Inspect frame timing in profile mode on the Samsung phone while scrolling, switching tabs and scrubbing during sync. | Requires phone profile inspection. |
| Release update | Install an optimized update over existing data; confirm startup, reminders, saved layout and background link. | Required before release; no release installation performed for this sweep. |

No tests were added or run for this sweep, following the existing project preference. A debug build and static analysis do not establish release behavior, sensor accuracy or overnight reliability.

### Next product pass

1. Extend personalization to individual secondary metrics after the populated layout review, rather than adding more fixed cards.
2. Extend the shared loading and failure treatment to the remaining device-specific subflows, and review freshness labels against populated data. Preserve sparse-coverage explanations beside the affected figures.
3. Make chart inspection accessible with a text summary and keyboard or screen-reader stepping. Button roles alone do not make every chart accessible.
4. Review each detail page's default information. Frequently checked readings should appear before More details; technical explanations can remain folded.
5. Refine tablet and desktop line lengths and chart widths after the phone layout is accepted.
6. Add a contextual action to exceptional ring states only when physical use demonstrates that it saves a step. Routine connection success should continue to stay quiet.

## Release criteria

The first screen must show useful measurements without scrolling past a connection card or coaching panel. Sync must not replace those measurements. A person must be able to find readiness, start a workout and open ring controls in one deliberate action. Text must remain readable at larger sizes, and reduced motion must stop decorative movement. Final quality acceptance requires the populated phone and physical-ring checks above.
