# Logi Cards

Two compact desktop cards show battery percentages for a Logitech keyboard and mouse. They sit behind windows at the upper right of each display, follow the active Omarchy theme, and take no space in the bar.

## Screenshots

![Logi Cards showing a charging keyboard in Starship Custom, a low mouse battery in Catppuccin Latte, and a fully charged keyboard in Tokyo Night](preview.png)

These screenshots use sample readings. Open each theme at full size below.

[Starship Custom](docs/screenshots/starship-custom.png) · [Catppuccin Latte](docs/screenshots/catppuccin-latte.png) · [Tokyo Night](docs/screenshots/tokyo-night.png)

## Requirements

- Omarchy with Quickshell service plugin support
- Solaar and its Python logitech_receiver library, available to /usr/bin/python
- GNU timeout (coreutils) and permission to access the receiver

Tested with an MX Keys Mini for Business and MX Master 4 for Business on a Logi Bolt receiver. Other Solaar receiver devices may work. Direct Bluetooth connections are unsupported. If several devices of one type respond, only the last one is shown.

## Install

Install Solaar if needed with `omarchy pkg add solaar`. Verify Solaar can see your devices, then run:

```sh
omarchy plugin add https://github.com/mhmodmonim/omarchy-logi-cards.git --enable
```

Disable any duplicate battery widget before enabling this plugin.

## Use

- Left-click either card to open Solaar. Right-click to refresh both readings.
- Readings refresh every 30 seconds, or once a minute if a device is unavailable. Wake sleeping devices before refreshing.
- A text warning appears at 15% or below when discharging. A lightning bolt and label in the theme’s accent color indicate charging, including slow charging. Full appears when reported by the device, independently of the percentage.
- English and Arabic labels are included.

The Python helper reads local receivers. The plugin sends no telemetry. Local applications can query device names and levels with `omarchy-shell logitechDesktop status`.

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
