#!/usr/bin/env bash
# Theme switcher: hyprland + waybar + rofi + kitty + swaync + wallpaper
# Usage: theme-switch.sh                    -> rofi menu of themes            (SUPER+SHIFT+T)
#        theme-switch.sh --layout           -> rofi menu of launcher layouts  (SUPER+SHIFT+D)
#        theme-switch.sh <theme>            -> apply a theme directly
#        theme-switch.sh --layout [name]    -> set the launcher layout for the active theme
# Themes live in ~/.config/themes/<name>/ ; "current" is a symlink to the active one.
# Launcher layouts live in ~/.config/rofi/layouts/<name>.rasi ; each theme's
# rofi-launcher.rasi is a symlink to the layout it uses.

THEMES="$HOME/.config/themes"
LAYOUTS="$HOME/.config/rofi/layouts"
WALLDIR="$HOME/Wallpapers"
MENU_THEME="$HOME/.config/rofi/powermenu/config.rasi"
active=$(basename "$(readlink "$THEMES/current")")
active_layout=$(basename "$(readlink "$THEMES/$active/rofi-launcher.rasi")" .rasi)

# "tokyo-night" -> "Tokyo Night" for display, and back again
pretty() { sed -E 's/-/ /g; s/(^| )([a-z])/\1\u\2/g' <<< "$1"; }
slug()   { tr '[:upper:] ' '[:lower:]-' <<< "$1"; }

pick() { # $1 prompt, stdin = entries
    local entries; entries=$(cat)
    echo "$entries" | rofi -dmenu -i -p "$1" -theme "$MENU_THEME" \
        -theme-str "window { width: 360px; } listview { lines: $(echo "$entries" | wc -l); }" \
        | sed "s/^[●[:space:]]*//" | { read -r r; slug "$r"; }
}

set_layout() {
    local layout; layout=$(slug "$1")
    if [[ -z $layout ]]; then
        layout=$(for f in "$LAYOUTS"/*.rasi; do
                     n=$(basename "$f" .rasi)
                     [[ $n == "$active_layout" ]] && echo "●  $(pretty "$n")" || echo "   $(pretty "$n")"
                 done | pick "Launcher ($(pretty "$active"))")
    fi
    [[ -z $layout ]] && exit 0
    if [[ ! -f $LAYOUTS/$layout.rasi ]]; then
        notify-send "Theme" "Unknown launcher layout: $(pretty "$layout")"; exit 1
    fi
    ln -sfn "../../rofi/layouts/$layout.rasi" "$THEMES/$active/rofi-launcher.rasi"
    notify-send -a "Theme" "Launcher Style" "$(pretty "$active") → $(pretty "$layout")"
}

theme=$(slug "$1")
if [[ $1 == --layout ]]; then
    set_layout "$2"; exit 0
fi

if [[ -z $theme ]]; then
    theme=$(for d in "$THEMES"/*/; do
                n=$(basename "$d")
                [[ $n == current ]] && continue
                [[ $n == "$active" ]] && echo "●  $(pretty "$n")" || echo "   $(pretty "$n")"
            done | pick "Theme")
fi
[[ -z $theme ]] && exit 0
if [[ ! -d $THEMES/$theme || $theme == current ]]; then
    notify-send "Theme" "Unknown theme: $(pretty "$theme")"
    exit 1
fi

ln -sfn "$theme" "$THEMES/current"

hyprctl reload >/dev/null                          # window borders, gaps, rounding, blur
pkill -SIGUSR2 -x waybar                            # waybar re-reads style
swaync-client -rs >/dev/null 2>&1                   # notification styles
pkill -SIGUSR1 -x kitty                             # live-reload kitty colours

if [[ -f $THEMES/$theme/wallpaper ]]; then
    wp="$WALLDIR/$(<"$THEMES/$theme/wallpaper")"
    [[ -f $wp ]] && awww img "$wp" -t grow --transition-pos center --transition-fps 180
fi

notify-send -a "Theme" "Theme Switched" "$(pretty "$theme")"
