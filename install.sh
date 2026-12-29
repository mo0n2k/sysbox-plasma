#!/usr/bin/env bash
# Installs every widget in widgets/ (or only the ones you name), each with its own copy of shared/.
#   ./install.sh [--restart] [widget...]
#   --restart  also restart the Plasma shell, needed to see changes to a widget already on the desktop
#   --remove   uninstall instead
set -euo pipefail
cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"

command -v kpackagetool6 >/dev/null || { echo "This needs KDE Plasma 6 (kpackagetool6 is missing)." >&2; exit 1; }

restart=false
remove=false
names=()
for arg in "$@"; do
    case $arg in
        --restart) restart=true ;;
        --remove) remove=true ;;
        -*) echo "unknown option: $arg" >&2; exit 1 ;;
        *) names+=("$arg") ;;
    esac
done
if [ ${#names[@]} -eq 0 ]; then
    for dir in widgets/*/; do names+=("$(basename "$dir")"); done
fi

installed=${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids
updated=false
for name in "${names[@]}"; do
    [ -f "widgets/$name/metadata.json" ] || { echo "no widget called $name" >&2; exit 1; }
    id=$(sed -n 's/.*"Id": *"\([^"]*\)".*/\1/p' "widgets/$name/metadata.json")

    if $remove; then
        if [ -d "$installed/$id" ]; then kpackagetool6 --type Plasma/Applet --remove "$id"; fi
        continue
    fi

    rm -rf "build/$name"
    mkdir -p build
    cp -r "widgets/$name" "build/$name"
    cp -r shared "build/$name/contents/ui/shared"
    if [ -d "$installed/$id" ]; then
        kpackagetool6 --type Plasma/Applet --upgrade "build/$name"
        updated=true
    else
        kpackagetool6 --type Plasma/Applet --install "build/$name"
    fi
done

if $restart; then
    if ! systemctl --user restart plasma-plasmashell.service 2>/dev/null; then
        echo "Couldn't restart the Plasma shell. Log out and in again to see the changes."
    fi
elif $updated; then
    echo "Is a widget you updated already on your desktop? Run ./install.sh --restart to see the changes."
fi
