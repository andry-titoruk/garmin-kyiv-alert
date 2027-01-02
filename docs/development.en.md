# For developers

[Українська версія](development.md) · [Setup guide](guide.en.md) · [How data updates](data-updates.en.md)

## Where things are

| File | Responsible for |
|---|---|
| `supabase/functions/kyiv-alert/core.ts` | Shrinks the NEPTUN response to a few hundred bytes |
| `supabase/functions/kyiv-alert/index.ts` | NEPTUN request, 10-second cache, `select 1` every 3 hours |
| `apps/alert-widget/source/Publisher.mc` | Widget background request, storage, passing data to the watch face, log |
| `apps/alert-widget/source/WidgetApp.mc` | Pages, buttons, a request every 30 s on the open map |
| `apps/alert-widget/source/HelpDraw.mc` | Help pages and the arcs next to buttons |
| `apps/kyiv-face/source/Receiver.mc` | Subscription to the widget's data |
| `apps/kyiv-face/source/AlertService.mc` | The watch face's own request when the widget is silent |
| `apps/kyiv-face/source/FaceView.mc`, `Scene.mc` | Slow layer (skyline, time, map) and fast layer (heart rate, steps, battery) |
| `shared/source/Link.mc` | Encoding of the string passed between the apps |
| `shared/source/Schedule.mc` | Background requests at :00, :05, :10 |
| `shared/source/AlertState.mc`, `AlertDraw.mc` | Alert state, the widget's large map (`screen`) and the watch face's small map (`badge`) |

## `kyiv-alert` response

| Field | Meaning |
|---|---|
| `t` | Response time, epoch seconds |
| `k`, `kl`, `ks` | Alert in Kyiv (0 or 1), level (1 yellow, 2 red, 0 not given), start time |
| `o` | Number of oblast raions under alert; 99 means the whole oblast |
| `os` | State of Kyiv Oblast |
| `n` | States of Zhytomyr, Chernihiv, Cherkasy, Poltava and Vinnytsia oblasts |
| `r` | States of Kyiv Oblast raions, in `Outlines.RAIONS` order |
| `th` | Up to 6 targets: `[type, count, km east, km south, heading or -1, distance or -1]`. The key is absent if target data is unavailable |

States: 1 calm; 2 yellow and 3 red in some raions; 4 yellow and 5 red everywhere.
Types: 0 UAV, 1 missile, 2 ballistic, 3 guided bomb, 4 MiG-31K, 5 reconnaissance, 6 FPV, 7 Shahed, 8 unknown.

## Passing data between the apps

The widget publishes a private Complication (id 0, `longLabel` is `kyiv-alert-link`) holding one string:
```
t,k,kl,ks,o,os,nnnnn,rrrrrrr,target,target,…,e
```
A target is `type:count:east:south:heading:distance`. A final `e` marks a complete string; `x` means target data is unavailable. The string is 36 characters when calm and was 179 in a test with 6 targets.

- If the states are damaged, the watch face drops the string and keeps its previous data.
- If only the targets are cut off, it shows states without targets.
- If the widget's data is over 590 seconds old, the watch face calls the function itself, then every 5 minutes.

The `?from=background|widget|face` parameter shows in the function logs who made the request.

## Rules that must hold

- Missing data, or data over 15 minutes old, is grey and never green.
- A NEPTUN failure is returned as 502, not as "no alert". An alert without a level counts as red.
- For `areaOnly`, show neither a point nor a distance. Do not treat `advisory` as a threat.
- The `neptun.in.ua` credit next to the data is mandatory. Poll NEPTUN at most once every 5 seconds.
- Garmin allows one background request every 5 minutes. Do not re-register a healthy schedule, or one update is lost.
- `fillPolygon` takes at most 64 points. Memory: 124 KB for the watch face, 64 KB for a background process.
- The watch face never turns into a full-screen map: the small map shows the alert, and the large one is in the widget only.
- The order of oblasts and raions must match in `core.ts` and `Outlines.mc`.

## Testing changes

There are no automated tests. Testing is manual, in the Forerunner 970 simulator.

1. Build **both** apps, since `shared` is part of each. Do not run several builds at once: the compiler may crash.
2. Check the states: calm, alert in the oblast, yellow and red levels in Kyiv, data over 15 minutes old. To do so, temporarily use a hard-coded dictionary in place of `AlertState.load()`.
3. Open every widget page, and check START, BACK and both map zoom levels.
4. Trigger a background event from the simulator menu and press OK in the window that opens.
5. Turn off the phone connection: no request should be sent, and the map should turn grey after 15 minutes.
6. Check the watch face entering sleep (black screen) and leaving it.
7. Look at memory use in the simulator's status bar during an alert.
8. On the watch: the widget and watch face show the same state.

Holding a button, battery use and behaviour after a restart can only be checked on the watch. Latest results: [CHANGELOG.en.md](../CHANGELOG.en.md).

## Generated files

| What | Command |
|---|---|
| `shared/source/Outlines.mc` | `node tools/map/make_outlines.mjs oblasts.geojson raions.geojson Outlines.mc`, both inputs from `neptun.in.ua` |
| `shared/fonts` | `python tools/fonts/make_fonts.py <font folder> <output folder>` |
| `docs/data-updates.en.bpmn` | `node tools/docs/make_bpmn.mjs docs/data-updates.en.bpmn en`. Export the PNG separately, for example from [demo.bpmn.io](https://demo.bpmn.io) |
