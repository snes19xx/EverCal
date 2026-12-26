# EverCal

A calendar for Linux, written in Flutter.

I made it specifically for tiling window managers like Hyprland.

The redesign is based on June, my custom design language. June is inspired by our physical and mathematical universe, and by books, cartography and geometry. The layout comes from old printed wall calendars: a picture on one side, the month on plain paper on the other.

**If you want the Material 3 version, please use [this release](https://github.com/snes19xx/EverCal/releases/tag/3.0).** Its code is under the [3.0 tag](https://github.com/snes19xx/EverCal/tree/3.0).

<p align="center"><img src="screenshots/june.png" width="50%" align="top" alt="June, month view in dark mode"><img src="screenshots/august.png" width="50%" align="top" alt="August, month view in light mode"><img src="screenshots/august_week.png" width="50%" align="top" alt="August, week view"><img src="screenshots/june_event.png" width="50%" align="top" alt="Adding an event in June"></p>

## What it does

- Month and week views. Weeks start on Monday.
- A day column with the weather and that day's events. You can close it when you want the space, and clicking a day brings it back.
- Add events yourself, repeating ones included.
- Import `.ics` files from Google Calendar, Outlook and so on.
- Read your local vdir calendars if you use `khal`. Those are read-only here, so edit them in khal.
- Light and dark. Auto follows `~/.cache/quickshell/theme_mode`, which should contain `light` or `dark`, and switches as soon as the file changes.
- Works with or without a titlebar, so it fits tiling window managers as well as KDE and GNOME.

## Plates

The picture beside the month is called a plate. None come with the app, so you add your own in Settings and pick one for each month. They look best at 800x1600. Anything else gets cropped to fit.

If you don't add any, the calendar just uses the whole window.

## Install

[![AUR version](https://img.shields.io/aur/version/evercal?logo=arch-linux&style=flat-square&color=blue)](https://aur.archlinux.org/packages/evercal)

On Arch, from the [AUR](https://aur.archlinux.org/packages/evercal):

```bash
yay -S evercal
```

Anywhere else, download the installer from the [releases page](https://github.com/snes19xx/EverCal/releases), then:

```bash
tar -xzvf EverCal_*_Installer.tar.gz
cd EverCal_Installer
sudo ./install_wm.sh   # no titlebar, for tiling window managers
sudo ./install_b.sh    # with a titlebar, for KDE, GNOME etc.
```

You only need one of the two scripts.

To build it yourself you need Flutter:

```bash
flutter build linux --release
```

## Your files

Everything is in `~/Documents/EverCal`: events you add, imports, plates and settings. Back up that folder and you have it all.

The weather comes from [Open-Meteo](https://open-meteo.com). Unless you set a city, your location is guessed from your IP address with ip-api.com.

## License

MIT. The fonts have their own licenses, listed in [assets/fonts/LICENSES.md](assets/fonts/LICENSES.md).
