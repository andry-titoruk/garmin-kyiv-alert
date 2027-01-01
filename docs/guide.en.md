# Setup guide

[Українська версія](guide.md) · [Home](../README.en.md)

The repository has no prebuilt `.prg` files: you build the apps with your own developer key and function address. The interface is in Ukrainian.

> [!IMPORTANT]
> After every installation, **open the widget “Тривога Київ” once**. It fetches the data and passes it to the watch face. Its background updates do not run until it has been opened; until then the watch face requests data itself, so the two may show different states.

## Requirements

| What | Why |
|---|---|
| Garmin Forerunner 970 | No other model is supported |
| Phone with Garmin Connect, Bluetooth and internet | Every request from the watch goes through the phone |
| Windows, Java 17, VS Code with the Monkey C extension | Building the apps |
| [Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/) with SDK 9.3.1 and the Forerunner 970 device | Compiler and simulator |
| Supabase account (the free plan is enough) and the [Supabase CLI](https://supabase.com/docs/guides/local-development) | The `kyiv-alert` function |

## 1. Deploy the function

From the repository root:
```
supabase login
supabase functions deploy kyiv-alert --no-verify-jwt --project-ref <your project>
```
Open `https://<your project>.supabase.co/functions/v1/kyiv-alert` in a browser. You should see JSON starting with `{"t":`.

The function answers anyone who knows the address, without a key. It returns public data only, but requests count towards your project's limits, so avoid publishing the address.

## 2. Create a key and set the address

1. In VS Code, run `Monkey C: Generate a Developer Key`. Keep the key outside the project and back it up: you cannot update the apps without it.
2. Put the function address into `ALERT_URL` in **both** files: `apps/alert-widget/source/Config.mc` and `apps/kyiv-face/source/Config.mc`.

## 3. Build both apps

Sign them with the **same key**, otherwise the watch face cannot see the widget's data.

- **VS Code:** open the `apps/alert-widget` folder (not the repository root) and run `Monkey C: Build for Device`. Repeat for `apps/kyiv-face`. F5 starts the simulator.
- **Command line**, from an app folder:
  ```
  java -Dfile.encoding=UTF-8 -jar <SDK>\bin\monkeybrains.jar -f monkey.jungle -o bin\app.prg -y <key> -d fr970
  ```
  Without `-Dfile.encoding=UTF-8`, Ukrainian letters turn into squares.

## 4. Install on the watch

1. Set the watch's USB mode to **MTP** and connect the cable.
2. Copy both `.prg` files, under different names, to `Internal Storage\GARMIN\Apps` and disconnect the cable. The files disappear from the folder after installation; this is normal.
3. Add “Тривога Київ” to your glances and **open it once**.
4. Select “Нічний Київ” as your watch face.

**Check:** the widget map shows “Оновлено” (updated) with the current time at the bottom, and the small map on the watch face is not grey.

## Widget buttons

A white arc next to a button means the button does something on this page, as in Garmin's built-in widgets.

| Button | Action |
|---|---|
| UP, DOWN | Map, legend, help |
| START on the map | Whole oblast or Kyiv zoomed in |
| START on the help page | Detailed pages: updates, data source, limits |
| BACK | Back, or exit from the main pages |
| Hold UP on the help page | Log of the last 8 transfers |

## Troubleshooting

| What you see | What to check |
|---|---|
| Grey map with “?” | Data is missing or over 15 minutes old. Is the phone nearby and online with Garmin Connect running? Has the widget been opened? Does the function address respond in a browser? |
| The function address does not respond | The project status in Supabase: free projects are paused for inactivity. Press “Restore” and wait a few minutes |
| The widget has data but the watch face is grey | Both apps must be signed with the same key, and both `Config.mc` files need the address |
| Watch face data is a few minutes old | Expected: Garmin allows one background request every 5 minutes. Open the widget for the latest state |
| Black screen | The watch face is at rest. Raise your wrist or press a button |
| Squares instead of letters | The build was run without `-Dfile.encoding=UTF-8` |

The log shows the time, the source (`фон` for background, `віджет` for the open widget), the string length or error code, and whether the data reached the watch face (`так` yes, `ні` no).

**This is not a warning system.** Rely on sirens and the official alert apps.
