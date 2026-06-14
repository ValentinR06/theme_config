#!/usr/bin/env bash

THEME_BASE_DIR="$HOME/.config/themes"

# Define the exact files that exist in EVERY theme folder
# Relative to the theme's root directory
TARGET_FILES=(
  "hypr/colors.lua"
  "quickshell/Colors.qml"
)

# 1. Get available theme names
get_themes() {
  find "$THEME_BASE_DIR" -maxdepth 1 -mindepth 1 -type d -exec basename {} \;
}

# 2. Swap symlinks for the chosen theme
apply_theme() {
  local theme=$1
  local theme_path="$THEME_BASE_DIR/$theme"

  if [ ! -d "$theme_path" ]; then
    echo "Error: Theme '$theme' does not exist."
    exit 1
  fi

  echo "Activating theme: $theme"

  # Loop through our known strict file list
  for relative_path in "${TARGET_FILES[@]}"; do
    local src_file="$theme_path/$relative_path"
    local target_link="$HOME/.config/$relative_path"

    # Verify the theme actually has the file before linking
    if [ -f "$src_file" ]; then
      # Ensure target config directory exists
      mkdir -p "$(dirname "$target_link")"

      # Atomically replace the symlink
      ln -sf "$src_file" "$target_link"
      echo "Linked: ~/.config/$relative_path"
    else
      echo "Warning: Expected file missing in theme: $relative_path"
    fi
  done

  # 3. Reload the system components
  reload_environment
}

# 3. Handle live reloading
reload_environment() {
  # --- Hyprland Borders & Window Settings ---
  hyprctl reload

  # --- Quickshell Refresh ---
  if pgrep -x quickshell >/dev/null; then
    # Send a sighup or force restart depending on your quickshell setup
    pkill -x quickshell && quickshell &
    disown
  fi
}

# --- Main Logic ---
if [ -z "$1" ]; then
  if command -v rofi &>/dev/null; then
    CHOICE=$(get_themes | rofi -dmenu -p "Select Theme")
    [ -n "$CHOICE" ] && apply_theme "$CHOICE"
  else
    echo "Usage: $0 <theme-name>"
    echo "Available themes:"
    get_themes
  fi
else
  apply_theme "$1"
fi
