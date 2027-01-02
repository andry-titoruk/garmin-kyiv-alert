# Changelog

[Українська версія](CHANGELOG.md)

## 2027-01-02: the watch face stays on screen during an alert

**Problem:** during an alert in Kyiv, the watch face itself drew a full-screen map. It looked like the widget, so it seemed impossible to get back to the watch face.

| What | Before | After |
|---|---|---|
| Main screen during an alert in Kyiv | A large map instead of the watch face | The normal watch face with time, heart rate, steps and battery |
| Where the watch face shows the alert | On the large map | On the small map at the upper right |
| Large map with targets | Watch face and widget | Widget only, opened the usual way |
| Kyiv dot on the small map | Red at any level | Yellow or red by level, larger during an alert |
| Oblast when only Kyiv is under alert | Orange | Green: the fill shows the oblast only |
| Watch face memory during an alert | 66.0 KB | 46.8 KB |

Checked in the simulator with test data: yellow and red levels in Kyiv, different oblast states, missing data, and entering and leaving sleep during an alert. Not checked on the watch yet.

**Updating:** rebuild and copy the watch face only. The widget and the function have not changed.

## 2027-01-01: reliability, battery and detailed help

### Why
- **The map went grey.** The free Supabase project had been paused. Supabase pauses projects with very little database activity, and `kyiv-alert` never touched the database, so this is the most likely cause. The fail-safe worked as designed: stale data was shown in grey, not green.
- **The watch seemed to drain faster.** A code review found unnecessary drawing and requests. The effect on battery life has not been measured yet.
- **New users had no explanation** of how often data updates and where it comes from.

### Before and after

| What | Before | After |
|---|---|---|
| Alert map on the watch face | Redrawn on every screen update, typically once a second | Drawn into a buffer once a minute or when new data arrives |
| Time, date, small map, sun position | Computed on every screen update | Once a minute or when new data arrives |
| Heart rate, steps, battery, step ring | Every screen update | Unchanged |
| Where the watch face gets data | Its own request, so its state could differ from the widget | From the widget: both show the same state |
| Requests while the widget is closed | Made by the watch face | Made by the widget in the background; by the watch face only if the widget goes silent |
| Timing of background requests | Every 5 minutes from launch, e.g. :33, :38, :43 | At :00, :05, :10 and so on |
| Background request with no phone connected | Sent | Skipped |
| Widget requests on the help pages | Every 30 s | None |
| Database calls from `kyiv-alert` | None | `select 1` once every 3 hours |
| START on the help page | Did nothing | Opens three detailed pages |
| Button hints in the widget | None | A white arc next to START or BACK, as in Garmin's built-in widgets |
| Watch face memory in the simulator: calm / alert | 42.8 / 61.4 KB | 47.0 / 66.0 KB of 123.9 KB |

Data refresh rates are unchanged: every 5 minutes on the watch face, every 30 seconds on the open widget map. Details and diagram: [docs/data-updates.en.md](docs/data-updates.en.md).

Targets beyond the upper right map edge now sit slightly closer to the centre so that the arc next to START does not cover them. They already showed direction only.

New documents: a [setup guide](docs/guide.en.md) and [developer notes](docs/development.en.md).

### Detailed help
START on the help page opens the detailed pages, UP and DOWN move between them, START or BACK returns.
- **Updates:** a timeline of watch face and widget requests, and the 15-minute limit after which the map turns grey.
- **Data source:** the path from NEPTUN to the watch face, the need for a phone, opening the widget once, limits on target count and distance.
- **Good to know:** this is not a warning system, possible delay, black screen at rest, a battery tip.

### Supabase function
- During the first 10 minutes of every third hour (UTC), a request from the watch also triggers `select 1`. No tables are read and nothing is written.
- It runs in the background: the watch does not wait for it, and a failure does not affect the response.
- The response format is unchanged, so older builds keep working.
- This lowers the risk of a pause but does not rule it out. Supabase does not say whether such a query counts as activity. Only a paid plan guarantees no pausing.

### Architecture
New chain: NEPTUN → function → phone → widget → watch face.
- The widget passes data through Garmin Complications as a single string of roughly 180 characters at most. Access is private: only apps signed with the same developer key can see it.
- If the string is damaged, the watch face keeps its previous data. If only the targets are cut off, it shows states without targets.
- If the widget is silent for about 10 minutes, the watch face calls the function itself, then every 5 minutes.
- Requests carry a `from` parameter (`background`, `widget`, `face`) so the function logs show their origin.
- The widget keeps a log of the last 8 transfers. It is hidden: hold UP on the help page.
- New permissions: Background and ComplicationPublisher for the widget, ComplicationSubscriber for the watch face.

The watch face now separates a slow layer (skyline, time, map) from a fast one (heart rate, steps, battery).

Background requests are aligned to five-minute marks. If the schedule drifts by more than 59 seconds, it is realigned the next time the watch face starts. Garmin requires at least 5 minutes between requests, so one such gap can last almost 10 minutes.

### Testing
| What | Where | Result |
|---|---|---|
| Old and new watch faces on the same data: calm, alert, no data | Simulator | Same appearance; the dark map background has a slightly different tint |
| Background update, minute change, entering and leaving sleep | Simulator, live data | Works |
| Widget pages, START and BACK | Simulator | Works |
| Requests at 15:10, 15:15, 15:20 and 15:25, with a watch face restart in between | Simulator and function logs | Arrived 2–3 seconds past the minute |
| Widget to watch face transfer, including from the background and with 6 targets | Simulator | Works, one request per 5 minutes instead of two |
| Widget to watch face transfer | Forerunner 970, short prototype check | No problems found |
| Watch face requests when the widget is silent | Simulator, shortened wait | Works |
| Arcs next to START and BACK: all pages, both zoom levels, yellow and red alerts, a target near the arc | Simulator, test data | Works |
| Scheduled `select 1` from the function | Supabase logs, first window after the update | The database answered |
| No request without a phone connection; data arrives again once it is restored | Simulator and function logs | Works |
| Battery use | Watch | Not measured yet |
| Widget background updates after a watch restart | Watch | Not checked yet |
| Hidden log (hold UP) and button arcs | Watch | Not checked yet |

### Updating
1. Deploy the function: `supabase functions deploy kyiv-alert --no-verify-jwt`.
2. Build both apps and copy the `.prg` files to `GARMIN\Apps`.
3. **Open the widget once** to start its background updates.

Requirements, commands and troubleshooting: [docs/guide.en.md](docs/guide.en.md).
