# sysbox for Plasma

Matching desktop widgets for KDE Plasma 6, in the spirit of Rainmeter skins. They share the look, and the
themes, of the [sysbox](https://github.com/mo0n2k/sysbox) system monitor for the Mac.

Each one is its own widget, so you can add, move and resize them separately.

![The now playing widget in three looks](docs/preview.png)

| Widget | What it shows |
| --- | --- |
| **sysbox now playing** | The song that is playing: cover, title, artist, album, progress and controls |

A system monitor is on its way.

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

## How now playing works

It reads players over MPRIS through the same module as Plasma's own Media Player widget. No Spotify login or API key.
It prefers Spotify while that is open, or uses any player if you choose that.

Spotify's position can be late after a change, so the widget keeps its own clock and asks for the real position after
every skip, seek and pause, and every 10 seconds while playing.

The only thing it loads from the internet is the album cover, from the address the player gives.

## Light on the computer

Measured in a small test window on a Ryzen desktop, as a share of one CPU core:

| Look | CPU |
| --- | --- |
| paused or nothing playing | 0% |
| playing, sysbox theme | 0.05% |
| playing, outline theme | 0.15% |
| playing, with an animated outline or aurora | about 1% |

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
`Bar`, `Cover` (rounded picture) and `IconButton`. A new one also needs a line in `shared/qmldir`.

`org.kde.plasma.private.mpris` is private to Plasma, so a Plasma update could change it. Only
`widgets/nowplaying/contents/ui/Player.qml` uses it.

## License

MIT, see [LICENSE](LICENSE).
