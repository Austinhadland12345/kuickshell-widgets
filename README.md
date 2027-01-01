# Kuickshell widgets

![Kuickshell widgets in block letters in a terminal window](docs/banner.svg)

19 desktop widgets for the [Kuickshell](https://github.com/Austinhadland12345/kuickshell)
desktop: Hyprland with the [lyne-dots](https://github.com/caioax/lyne-dots) Quickshell shell.
They sit on the wallpaper behind your windows and take their colours from your theme,
including themes you make yourself.

**Based on iNiR by snowarch (https://github.com/snowarch/inir)**, with the visualiser from
Caelestia and the disk card from almenscorner's dots. All of it is modified: see
[CREDITS.md](CREDITS.md).

![Kuickshell with five widgets in the Ember theme: clock, weather, calendar, vitals and now playing](docs/pictures/desktop-ember.jpg)

They follow any theme, dark or light:

| Ocean | Forest | Paper |
|---|---|---|
| ![The same desktop in blue](docs/pictures/desktop-ocean.jpg) | ![The same desktop in green](docs/pictures/desktop-forest.jpg) | ![The same desktop in a light theme](docs/pictures/desktop-paper.jpg) |

| Arranging them | Settings, Widgets |
|---|---|
| ![Widgets with outlines, size and remove buttons, and a bar to add more](docs/pictures/arrange.jpg) | ![The page with a switch and options for each widget](docs/pictures/settings.jpg) |

The city, music, notes and tasks in the pictures are made up.

## Use

- **Right-click a widget** to arrange: drag it, change its size, take it away or add another.
  Press Esc or Done when finished.
- **Settings, Widgets** shows or hides each one, holds their options, and installs,
  updates and removes them. Each screen has its own layout.
- Five start on the desktop: clock, weather, calendar, vitals and now playing.
- They stop updating while windows cover them, in fullscreen and on the lock screen.

## Install

You need the lyne-dots shell, Python 3 and git. Clone this repository, then:

```bash
integration/install.sh            # adds the desktop layer and its Settings page to the shell
bin/kuickshell-widgets install --all
```

`integration/install.sh --check` only tells you whether it fits. It keeps a copy of each
file it changes in `~/.lyne-dots/.data/kuickshell-widgets/backups/`.

Later, from anywhere:

```bash
kuickshell-widgets list
kuickshell-widgets install clock notes
kuickshell-widgets remove mascot
kuickshell-widgets update         # the newest release, never unfinished work
```

Updating lyne-dots itself may ask about these changes: choose to stash them, or run
`integration/install.sh` again afterwards.

## Uninstall

```bash
integration/uninstall.sh
kuickshell-widgets remove --all
rm -r ~/.local/share/kuickshell/bin ~/.local/share/kuickshell/widgets* ~/.local/bin/kuickshell-widgets
```

Your notes, tasks and screen time stay in `~/.local/share/kuickshell/data` until you delete it.

## The widgets

| Picture | Id | Name | What it shows | Privacy |
|---|---|---|---|---|
| <img src="docs/pictures/clock.png" width="220" alt="Clock and date"> | `clock` | **Clock and date** | An analogue clock with today's date | Nothing leaves or is recorded |
| <img src="docs/pictures/weather.png" width="220" alt="Weather forecast"> | `weather` | **Weather forecast** | The weather now and over the next hours | Sends your city, or a location guessed from your internet address, to the weather service the shell already uses |
| <img src="docs/pictures/month-calendar.png" width="220" alt="Month calendar"> | `month-calendar` | **Month calendar** | The month with today and the holidays marked | Nothing leaves or is recorded |
| <img src="docs/pictures/vitals.png" width="220" alt="Vitals"> | `vitals` | **Vitals** | Processor, memory and graphics use | Nothing leaves or is recorded |
| <img src="docs/pictures/now-playing.png" width="220" alt="Now playing"> | `now-playing` | **Now playing** | Cover, song, progress and play buttons | Nothing leaves or is recorded |
| <img src="docs/pictures/visualizer.png" width="220" alt="Audio visualiser"> | `visualizer` | **Audio visualiser** | Bars that move with the sound | Nothing leaves or is recorded |
| <img src="docs/pictures/lyrics.png" width="220" alt="Lyrics"> | `lyrics` | **Lyrics** | The lyrics of the song, line by line | Sends the artist and title to the lyrics sites the shell already uses |
| <img src="docs/pictures/uptime.png" width="220" alt="Uptime"> | `uptime` | **Uptime** | How long the computer has been on | Nothing leaves or is recorded |
| <img src="docs/pictures/batteries.png" width="220" alt="Batteries"> | `batteries` | **Batteries** | The charge of the laptop and its devices | Nothing leaves or is recorded |
| <img src="docs/pictures/system-disk.png" width="220" alt="System and disks"> | `system-disk` | **System and disks** | What is in use, and what fills the disk | Nothing leaves or is recorded |
| <img src="docs/pictures/network-speed.png" width="220" alt="Network speed"> | `network-speed` | **Network speed** | Download and upload as a small graph | Nothing leaves or is recorded |
| <img src="docs/pictures/notes.png" width="220" alt="Notes"> | `notes` | **Notes** | Sticky notes that stay on the desktop | Kept in a file on this computer |
| <img src="docs/pictures/tasks.png" width="220" alt="Tasks"> | `tasks` | **Tasks** | A to-do list to tick off | Kept in a file on this computer |
| <img src="docs/pictures/timers.png" width="220" alt="Timers"> | `timers` | **Timers** | Countdown, stopwatch and focus timer | Nothing leaves or is recorded |
| <img src="docs/pictures/screen-time.png" width="220" alt="Screen time"> | `screen-time` | **Screen time** | How long each app was in use today | Off until you turn it on. Counts app names only, never window titles, and keeps two days on this computer |
| <img src="docs/pictures/kanji.png" width="60" alt="Kanji poster"> | `kanji` | **Kanji poster** | Large Japanese lettering on the wallpaper | Nothing leaves or is recorded |
| <img src="docs/pictures/quote.png" width="220" alt="Quote"> | `quote` | **Quote** | A phrase set like a magazine headline | Nothing leaves or is recorded |
| <img src="docs/pictures/photo-frame.png" width="220" alt="Photo frame"> | `photo-frame` | **Photo frame** | A picture of yours, or a slideshow | Nothing leaves or is recorded |
| <img src="docs/pictures/mascot.png" width="110" alt="Mascot"> | `mascot` | **Mascot** | A small cat that blinks, naps and hops | Nothing leaves or is recorded |

`visualizer` needs the `cava` package and `kanji` needs `noto-fonts-cjk`.

## More

- [docs/WIDGETS.md](docs/WIDGETS.md): write a widget, run the tests
- [docs/INSTALLER.md](docs/INSTALLER.md): the interface the Kuickshell installer uses

GPL-3.0. This comes without any warranty.
