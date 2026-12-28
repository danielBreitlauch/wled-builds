# WLED builds with own usermods

Builds stock [WLED](https://github.com/wled/WLED) releases with the usermods my devices need, and publishes them as releases of this repo. WLED 16 reports which repo and build it came from, so Home Assistant (2026.10 or newer) offers these builds through its normal Update button.

| Environment | Release name | Usermods | Set in WLED | Fixed in the firmware |
|---|---|---|---|---|
| `wled_dht` | `ESP32_PIR_RELAY_DHT` | PIR, multi relay, DHT | PIR pin (default 32), relay pin (default 17) | DHT22 on GPIO 16, one relay |
| `wled_pir` | `ESP32_PIR` | PIR | PIR pin (default 21), switch pin (default 19) | |
| `wled_dht_esp8266` | `ESP8266_DHT` | DHT | | DHT22 on GPIO 1 |
| `wled_staircase` | `ESP32_STAIRCASE` | [Animated_Staircase](usermods/Animated_Staircase) with position sensor | all pins, `usePositionSensor` | |
| `wled_athom_audio` | `ESP32_ATHOM_AUDIO` | audioreactive | all pins (defaults match the Athom Sound Reactive Controller) | |

`wled_dht_esp8266` is for an ESP8266, all others for the classic ESP32, each with 4 MB flash. Only `wled_athom_audio` includes `audioreactive`. `wled_dht`, `wled_pir` and `wled_dht_esp8266` leave out features their devices don't use, such as Alexa, Hue sync, infrared and 2D.

## Files

- `platformio_override.ini`: one `[env:...]` block per kind of device
- `usermods/<name>/`: own usermods, copied into WLED before each build
  - `Animated_Staircase`: WLED's own usermod plus the position sensor, from the branch [`staircase-position-sensor`](https://github.com/danielBreitlauch/WLED/tree/staircase-position-sensor). It replaces the version that comes with WLED. Once a stable WLED release includes the position sensor, delete this folder.
  - `Distance_Staircase`: the older staircase usermod, not used by any build. Its settings have different names.
- `.github/workflows/build.yml`: checks daily for a new stable WLED release and builds everything
- `devenv.nix`: tools for building locally

## Release a build

The repo has to be **public**, because Home Assistant can't read a private one. New WLED versions are built automatically. To start a build by hand, use **Actions > Build custom WLED > Run workflow**.

If one environment fails to compile, nothing is published for any device.

## Build locally

```bash
direnv allow                          # or: devenv shell
wled-build                            # latest stable WLED, all environments
wled-build v16.1.0 wled_staircase     # one version, one environment
```

The firmware ends up in `.wled/build_output/release/`.

## Move a device to these builds

1. Back up the configuration and presets under Config > Security & Updates. If the device uses an IR remote with its own key mapping, also save `http://<device>/ir.json`, which isn't part of that backup.
2. Install the matching build once by hand:
   - **ESP8266, or ESP32 from 0.15.3 on:** upload the file from the release under Config > Security & Updates > Manual OTA Update. If WLED complains about the release name, tick "Ignore firmware validation" this one time.
   - **ESP32 with an older version:** use USB, because the old bootloader may not start the new firmware. Connect the device, then build and upload from a clone of this repo:

     ```bash
     wled-build v16.1.0 wled_athom_audio
     pio run -d .wled -e wled_athom_audio -t upload
     ```

     This replaces the bootloader and the firmware but keeps the settings, as long as the device uses WLED's standard 4 MB layout. Don't write the release file to `0x10000` by itself: that keeps the old bootloader.
3. Check the pins under Config > Usermods and Config > LED & Hardware.

After that, updates come through Home Assistant. It doesn't offer a rebuild of the version a device already runs, so upload those by hand.

## Add a device type

Add an `[env:...]` block with its own `WLED_RELEASE_NAME` to `platformio_override.ini`, and list it in `default_envs`. An own usermod also needs a folder in `usermods/` with a `library.json` that sets `"libArchive": false`, and has to end with `REGISTER_USERMOD(...)`.
