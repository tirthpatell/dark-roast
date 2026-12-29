<p align="center"><img src="docs/icon.png" width="160" alt="Dark Roast icon: a cup of coffee with a crescent moon in it"></p>
<h1 align="center">Dark Roast</h1>
<p align="center">Keeps your Mac awake and lets the display go dark.</p>
<p align="center"><a href="https://github.com/tirthpatell/dark-roast/releases/latest/download/Dark-Roast.dmg"><b>Download for Mac</b></a> · macOS 14 or newer · Apple silicon and Intel</p>

Downloads, builds and remote sessions keep running while your monitor is off. It also works with a closed MacBook on an external display, where
macOS would normally go to sleep as soon as the monitor is switched off.

- **Click the cup** to keep your Mac awake, and click again to stop. A full cup means it is on.
- **Right-click** for the menu: turn the display off now, or stay awake for 5 minutes up to 5 hours.

<p align="center"><picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/settings-dark.png">
  <img src="docs/settings-light.png" width="480" alt="The settings window">
</picture></p>

## Good to know

- **The display follows your Lock Screen settings.** Dark Roast does not have its own timer for it. Another app that keeps the display on, such as
  a video call, still wins; `pmset -g assertions` shows which one.
- **Closed lid:** this needs power and an external display. Unplug the Mac and it goes to sleep as usual. If your monitor also charges your Mac
  and stops doing so when it is switched off, a closed Mac goes to sleep too.
- **Keep apps active** stops chat apps from showing you as away, and is off at first. It sends macOS a mouse movement that goes nowhere, which needs
  the display on and a broad permission: System & App Protection Override on macOS 27.3 or newer, Accessibility before macOS 27. Everything else
  works without any permission.
- **Network:** Dark Roast contacts GitHub when you choose Check for Updates, and never otherwise.

## Build

Needs Xcode 26 or newer.

```sh
swift test
./build.sh           # build/Dark Roast.app
./build.sh install   # the same, copied to /Applications
```

`./build.sh dmg` makes the signed download; the variables it needs are at the top of the script.

[MIT License](LICENSE)
