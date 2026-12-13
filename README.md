<img src="docs/logo.svg" alt="" width="88" align="right">

# Logi Cards

By [Mahmoud Abdelmoneim](https://github.com/mhmodmonim)

Logi Cards shows a compact desktop card for each detected Logitech keyboard and mouse with a battery reading. The cards sit behind windows at the upper right of each display, follow the active Omarchy theme, and take no space in the bar.

## Screenshots

![Logi Cards showing a charging keyboard in Starship Custom, a low mouse battery in Catppuccin Latte, and a fully charged keyboard in Tokyo Night](preview.png)

These screenshots use sample readings. Open each theme at full size below.

[Starship Custom](docs/screenshots/starship-custom.png) · [Catppuccin Latte](docs/screenshots/catppuccin-latte.png) · [Tokyo Night](docs/screenshots/tokyo-night.png)

## Device support

Solaar reads supported receiver devices and directly connected Bluetooth and USB peripherals. UPower can supply a fallback reading for Logitech mice and keyboards it identifies, including some Bluetooth devices. A wired device needs to report a battery to appear. Compatibility depends on model, connection, permissions and driver support.

- Tested on a Logi Bolt receiver with an MX Keys Mini for Business and MX Master 4 for Business. Direct connections and multiple devices of the same kind were tested with simulated readings.
- Cards appear and disappear as readings become available or devices go offline. Scroll over the stack if it exceeds the available desktop height.
- Devices that report only a coarse level show a word such as **Normal** or **Low battery** without a percentage bar.
- The reader tries to match duplicate reports by identifier or model. Inconsistent identifiers and model names can cause duplicates.

## Requirements

- Omarchy with Quickshell service plugin support, system Python and GNU timeout (coreutils)
- Solaar with its Python logitech_receiver library and receiver access for direct hardware polling
- UPower and python-gobject for the optional system D-Bus fallback

## Install

Install Solaar if needed with `omarchy pkg add solaar`. Verify Solaar can see your devices, then run:

```sh
omarchy plugin add https://github.com/mhmodmonim/omarchy-logi-cards.git --enable
```

Disable any duplicate battery widget before enabling this plugin.

## Frosted glass

The cards use translucent theme colors by default. For background blur on Hyprland with Lua configuration, enable compositor blur and add this rule to `~/.config/hypr/looknfeel.lua` once.

```lua
hl.layer_rule({
  match = { namespace = "^logitech-desktop$" },
  blur = true,
  ignore_alpha = 0.3,
})
```

Run `hyprctl reload` and check `hyprctl configerrors`. The rule applies only to Logi Cards. Remove it to turn off the blur. The plugin leaves your Hyprland configuration untouched.

## Use

- Left-click either card to open Solaar. Right-click to refresh both readings.
- Readings refresh every 30 seconds, or once a minute if no devices are detected. Wake sleeping devices before refreshing.
- A text warning appears at 15% or below or for a reported low, critical or empty level when discharging. A lightning bolt and label in the theme’s accent color indicate charging, including slow charging. Full appears when reported by the device, independently of the percentage.
- English and Arabic labels are included.

The Python helper reads local devices and UPower. The plugin sends no telemetry. Local applications can query device names and levels with `omarchy-shell logitechDesktop status`. In v2 this returns a JSON array of device readings. Serial numbers are used locally for matching and excluded from the output.

## Manage

```sh
omarchy plugin disable logi-cards.desktop
omarchy plugin enable logi-cards.desktop
omarchy plugin update logi-cards.desktop
omarchy plugin remove logi-cards.desktop
```

Removing the plugin leaves Solaar installed. This community project is independent of Logitech and Omarchy.

## License

[MIT](LICENSE)
