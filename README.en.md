# Kyiv Alert for Garmin: an air-raid alert map and the Night Kyiv watch face

[Українська версія](README.md)

Two apps for the Garmin Forerunner 970: a widget with a live map of air-raid alerts and targets around Kyiv, and a watch face that shows the alert state over a city skyline following the real position of the sun.

| Day | Night, daily goal reached | Alert in Kyiv |
|:---:|:---:|:---:|
| ![Watch face by day](docs/images/face-day.png) | ![Watch face at night](docs/images/face-night.png) | ![Alert screen](docs/images/map-alert.png) |

| Oblast map | Kyiv zoomed in | Legend |
|:---:|:---:|:---:|
| ![Oblast map](docs/images/map-calm.png) | ![Kyiv zoomed in](docs/images/map-zoom.png) | ![Legend page](docs/images/legend.png) |

*Connect IQ simulator screenshots with test alerts and targets.*

> [!WARNING]
> This is not a warning system. The watch face gets data at most once every 5 minutes, and only while a connected phone is nearby. Rely on sirens and the official alert apps.

## Features

**Widget**
- Separate states for Kyiv, the seven raions of Kyiv Oblast and five neighbouring oblasts, with yellow and red levels.
- Targets on the map with type, heading and distance to the centre of Kyiv.
- START changes the zoom; UP and DOWN switch between the map, legend and help pages.

**Watch face**
- Day, twilight and night computed on the watch from the sun's position over Kyiv, plus the real moon phase.
- At night the windows light up once the daily step or floor goal is met. The yellow ring shows step progress.
- A small oblast map with a separate dot for Kyiv, and a full-screen map during an alert in Kyiv.
- A fully black screen at rest to save battery.

## How it works

```mermaid
flowchart LR
    N[NEPTUN API<br>about 30 KB] --> F[Supabase Edge Function<br>kyiv-alert]
    F -->|a few hundred bytes| P[Phone<br>Garmin Connect]
    P --> C[Watch face<br>every 5 min in background]
    P --> W[Widget<br>every 30 s while open]
```

A watch face's background process has 64 KB of memory and can pass on about 8 KB, so the watch never handles the full NEPTUN response. The function keeps only the relevant regions and up to six nearest targets within 250 km. There is no database, and the watch sends no personal data.

**Fail-safe choices**
- Missing data, or data older than 15 minutes, is shown in grey and never in green.
- An upstream failure is returned as an error, not as "no alert".
- An alert without a level is treated as red.
- If only a target's region is known, no point or distance is shown.
- A target beyond the map edge is dimmed: its direction is right, its position is not.

**Platform constraints**
- `fillPolygon` accepts at most 64 points, so outlines are simplified and split. Shared borders are simplified once, which leaves no gaps between neighbours.
- The skyline is drawn into a buffer once a minute instead of every second.
- The alert screen on the watch face uses about 61 of 124 KB of memory.

## Tech stack

Monkey C (Connect IQ SDK 9.3.1), TypeScript on Deno (Supabase Edge Functions), Node.js for map outlines, Python for bitmap fonts.

## Build

You need Java 17, the [Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/) with SDK 9.3.1 and the Forerunner 970 device, and your own Garmin developer key.

1. Deploy the function: `supabase functions deploy kyiv-alert --no-verify-jwt`.
2. Put its address into `ALERT_URL` in both `apps/*/source/Config.mc` files.
3. From an app folder, run:
   ```
   java -Dfile.encoding=UTF-8 -jar <SDK>\bin\monkeybrains.jar -f monkey.jungle -o bin\app.prg -y <key> -d fr970
   ```
4. Set the watch's USB mode to MTP and copy the `.prg` files to `GARMIN\Apps`.

## Limitations

Only the Forerunner 970 (454×454) is supported, and the interface is in Ukrainian. Target coordinates are approximate and can be off by several kilometres or more.

## Credits

Alerts, targets and boundaries: [NEPTUN](https://neptun.in.ua/). Font: Roboto Condensed, SIL OFL 1.1 (`tools/fonts/LICENSE.txt`).

## License

The code is released under the [MIT License](LICENSE). The font and NEPTUN data are covered by their own terms.
