# Kyiv Alert for Garmin: an air-raid alert map and the Night Kyiv watch face

[Українська версія](README.md) · [Setup guide](docs/guide.en.md) · [For developers](docs/development.en.md) · [Changelog](CHANGELOG.en.md)

Two apps for the Garmin Forerunner 970: a widget with a live map of air-raid alerts and targets around Kyiv, and a watch face that shows the alert state over a city skyline following the real position of the sun.

| Day | Night, daily goal reached | Alert in Kyiv |
|:---:|:---:|:---:|
| ![Watch face by day](docs/images/face-day.png) | ![Watch face at night](docs/images/face-night.png) | ![Watch face during an alert](docs/images/face-alert.png) |

| Widget: oblast map | Alert in Kyiv | Kyiv zoomed in | Legend | Detailed help |
|:---:|:---:|:---:|:---:|:---:|
| ![Oblast map](docs/images/map-calm.png) | ![Map during an alert](docs/images/map-alert.png) | ![Kyiv zoomed in](docs/images/map-zoom.png) | ![Legend page](docs/images/legend.png) | ![Updates help page](docs/images/help-updates.png) |

*Connect IQ simulator screenshots with test alerts and targets.*

> [!WARNING]
> This is not a warning system. The watch face gets data at most once every 5 minutes, and only while a connected phone is nearby. Rely on sirens and the official alert apps.

## Quick start

You need a Forerunner 970, a phone with Garmin Connect and internet, Windows with Java 17 and Connect IQ SDK 9.3.1, and a Supabase account. There are no prebuilt `.prg` files: you build the apps with your own key.

1. Deploy the `kyiv-alert` function to your Supabase project.
2. Put its address into `ALERT_URL` in both `apps/*/source/Config.mc` files.
3. Build both apps with the **same developer key** and copy the `.prg` files to the watch.
4. **Open the widget “Тривога Київ” once.** Its background updates, which feed the watch face, do not run until you do.
5. Select the watch face “Нічний Київ”.

Commands and troubleshooting: [docs/guide.en.md](docs/guide.en.md).

## Features

**Widget**
- Separate states for Kyiv, the seven raions of Kyiv Oblast and five neighbouring oblasts, with yellow and red levels.
- Targets on the map with type, heading and distance to the centre of Kyiv.
- START changes the zoom; UP and DOWN switch between the map, legend and help pages. START on the help page opens details on update rates, the data source and limits.
- A white arc next to START or BACK shows that the button does something here, as in Garmin's built-in widgets.

**Watch face**
- Day, twilight and night computed on the watch from the sun's position over Kyiv, plus the real moon phase.
- At night the windows light up once the daily step or floor goal is met. The yellow ring shows step progress.
- A small map at the upper right: the fill shows the oblast, the dot shows Kyiv (green, yellow or red). The dot is larger during an alert in Kyiv. The large map is in the widget only.
- A fully black screen at rest to save battery.

## How it works

```mermaid
flowchart LR
    N[NEPTUN API<br>about 30 KB] --> F[Supabase Edge Function<br>kyiv-alert]
    F -->|a few hundred bytes| P[Phone<br>Garmin Connect]
    P --> W[Widget<br>every 5 min in background,<br>every 30 s while open]
    W --> C[Watch face]
    P -.->|if the widget is silent| C
```

[![BPMN diagram of data updates](docs/data-updates.en.png)](docs/data-updates.en.md)

Behaviour in different conditions and the BPMN file: [docs/data-updates.en.md](docs/data-updates.en.md).

An app's background process has 64 KB of memory and can pass on about 8 KB, so the watch never handles the full NEPTUN response. The function keeps only the relevant regions and up to six nearest targets within 250 km. Nothing is stored, and the watch sends no personal data. Every 3 hours the function runs `select 1` so that a free Supabase project is not paused for inactivity.

**Fail-safe choices**
- Missing data, or data older than 15 minutes, is shown in grey and never in green.
- An upstream failure is returned as an error, not as "no alert".
- An alert without a level is treated as red.
- If only a target's region is known, no point or distance is shown.
- A target beyond the map edge is dimmed: its direction is right, its position is not.

**Platform constraints**
- `fillPolygon` accepts at most 64 points, so outlines are simplified and split. Shared borders are simplified once, which leaves no gaps between neighbours.
- The skyline and alert map are drawn into a buffer once a minute or when new data arrives, not every second.
- The watch face uses about 47 of 124 KB of memory.

## Tech stack

Monkey C (Connect IQ SDK 9.3.1), TypeScript on Deno (Supabase Edge Functions), Node.js for map outlines, Python for bitmap fonts.

Response format, the link between the apps, safety rules and testing: [docs/development.en.md](docs/development.en.md).

## Limitations

Only the Forerunner 970 (454×454) is supported, and the interface is in Ukrainian. Target coordinates are approximate and can be off by several kilometres or more.

## Credits

Alerts, targets and boundaries: [NEPTUN](https://neptun.in.ua/). Font: Roboto Condensed, SIL OFL 1.1 (`tools/fonts/LICENSE.txt`).

## License

The code is released under the [MIT License](LICENSE). The font and NEPTUN data are covered by their own terms.
