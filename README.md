# sysbox for Plasma

Matching desktop widgets for KDE Plasma 6, in the spirit of Rainmeter skins. They share the look, and the
themes, of the [sysbox](https://github.com/mo0n2k/sysbox) system monitor for the Mac.

Each one is its own widget, so you can add, move and resize them separately.

![The system monitor in several looks](docs/monitor.png)

![The now playing widget in three looks](docs/preview.png)

| Widget | What it shows |
| --- | --- |
| **sysbox** | A system monitor: CPU, GPU, memory, temperature, network, storage and more |
| **sysbox now playing** | The song that is playing: cover, title, artist, album, progress and controls |

## Install

You need KDE Plasma 6. These widgets are made and tested on Plasma 6.8. You don't need to be root.

```bash
git clone https://github.com/mo0n2k/sysbox-plasma.git
cd sysbox-plasma
./install.sh
```

Then right-click the desktop, choose the option to add widgets, and search for "sysbox".
To change a widget, right-click it and choose the option to configure it.

**Update:** `git pull`, then `./install.sh --restart`. Plasma only reads a widget's code when it starts, so
`--restart` restarts the desktop shell. Your open windows stay as they are.

**Remove:** `./install.sh --remove`

## Make it look like yours

Every widget has a "Look" page with thirteen themes: sysbox, glass, paper, terminal, ember, bare, outline,
blueprint, receipt, gauge, neon, pixel and aurora. Everything that makes a theme special, such as the torn paper,
the block bars or the glow, is a setting you can mix with the rest: background, outline, corners, bars, fonts,
colors, sizes, spacing and motion.

![The themes, and two looks with the album cover as background](docs/themes.png)

- **Save** keeps your look in the list, for all sysbox widgets.
- **Copy** and **Paste** share a look as text. The text of a theme file from the Mac app works too.
- **Motion** is off until you turn on "animate". It also stays off if animations are off in the system settings.
- The Mac app's glass theme blurs what is behind it. Plasma widgets can't do that, so here it is a clear pane.

The now playing widget can also take its accent color from the album cover, use the blurred cover as its background,
be wide or tall, and leave out any part you don't want.

## What the system monitor shows

| Stat | Parts |
| --- | --- |
| cpu | bar, graph, one bar per core, clock, load |
| gpu | bar, graph, clock, memory |
| ram | bar, graph, used, total, swap |
| temperature | cpu, gpu |
| network | graph, download, upload, totals since the computer started |
| storage | bar, used, free, read, write, for all drives together or one of them |
| battery | bar, state. Only on a computer that has one |
| power | graph and number for the graphics card |
| system | date, time, uptime, system, kernel |
| processes | the programs that use the most cpu or ram |

On its "Stats" page you turn each stat and each part on or off, put them in order, and choose 1 to 4 columns, how
often it updates, how long the graphs are, and the units. Power, system and processes are off at first.

To get separate panels, add the widget more than once and give each one its own stats.

The widget gets shorter or taller by itself when you turn stats or parts on or off. A size you choose by hand stays
until the next such change: extra height makes the graphs taller, and too little height shrinks everything to fit.

The numbers come from Plasma's own sensor service, the one System Monitor uses. What your computer doesn't report
shows as "n/a". The battery stat hasn't been tried on a real laptop yet.

## How now playing works

Click the progress bar to jump to that spot in the song, or drag its handle. The handle shows while the mouse is over
the widget.

It reads players over MPRIS through the same module as Plasma's own Media Player widget. No Spotify login or API key.
It prefers Spotify while that is open, or uses any player if you choose that.

Spotify's position can be late after a change, so the widget keeps its own clock and asks for the real position after
every skip, seek and pause, and every 10 seconds while playing.

The only thing it loads from the internet is the album cover, from the address the player gives.

## Light on the computer

Measured in a small test window on a Ryzen desktop, as a share of one CPU core:

| Widget | CPU |
| --- | --- |
| now playing, paused or nothing playing | 0% |
| now playing, sysbox theme | 0.05% |
| now playing, outline theme | 0.15% |
| system monitor, as it comes | 0.1% |
| system monitor, with processes | about 1% |
| either one with an animated outline or aurora | about 1% |

While a system monitor is showing, Plasma's sensor service uses about 0.3% more, and 0.15% on top of that to read an
NVIDIA card. The monitor only reads what it shows, and draws once per update.

## For developers

```
shared/              the look: themes, and the parts widgets are drawn with
widgets/<name>/      one folder per widget
install.sh           copies shared/ into each widget, then installs it
build/               made by install.sh, never edit it
```

The themes and the default colors are in `shared/themes.js`. "sysbox blue" is `#9ED1FA`.

### How to add a widget

1. Make `widgets/<name>/metadata.json`. Copy the one from `widgets/nowplaying` and change `Id`, `Name`,
   `Description`, `Icon` and `Category`. The `Id` must be unique, such as `org.sysbox.<name>`.
2. Make `widgets/<name>/contents/ui/main.qml`:

   ```qml
   import QtQuick
   import org.kde.plasma.core as PlasmaCore
   import org.kde.plasma.plasmoid
   import "shared" as Sysbox

   PlasmoidItem {
       Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
       preferredRepresentation: fullRepresentation
       fullRepresentation: Item {
           Sysbox.Look { id: theLook; json: Plasmoid.configuration.look }
           Sysbox.Panel { id: panel; anchors.fill: parent; look: theLook; title: "hello" }
           Sysbox.Label { x: panel.inner.x; y: panel.inner.y; look: theLook; text: "hello" }
       }
   }
   ```

3. For the settings, copy `contents/config/` and `contents/ui/ConfigLook.qml` from `widgets/nowplaying`. Keep the
   `look` entry in `main.xml`: it holds the theme. Take out the entries and pages you don't need.
4. Run `./install.sh <name>`.

`shared` only exists inside a widget after `install.sh` has copied it there. The shared parts are `Look` (colors and
sizes of a theme), `Panel` (background and outline), `LookPage` (the settings page), `Label`, `ScrollLabel` (long text),
`Bar`, `Graph`, `Divider`, `Cursor`, `Cover` (rounded picture) and `IconButton`. A new one also needs a line in `shared/qmldir`.

`org.kde.plasma.private.mpris` and `org.kde.plasma.private.battery` are private to Plasma, so a Plasma update could
change them. Only `Player.qml` in now playing and `Battery.qml` in the monitor use them. `Fit.qml` in the monitor resizes
the widget through the desktop's own layout, which isn't a public interface either. Without it the size just stays.

`widgets/monitor/contents/ui/stats.js` lists every stat and its sensors. To add a number to the monitor, add a line there.

## License

MIT, see [LICENSE](LICENSE).
