#!/usr/bin/env bash
#
# Helpers for writing shell config and settings, so re-running setup.sh doesn't duplicate
# lines or undo what the user has changed since the first run.

# append_once LINE FILE: append LINE to FILE unless FILE already contains that exact line.
append_once() {
  touch "$2"
  grep -qxF -- "$1" "$2" || echo "$1" >> "$2"
}

# move_shell_line LINE FROM TO: make sure LINE is in TO (once) and no longer in FROM, where
# an earlier version of setup put it. Rewrites FROM in place, keeping its other lines.
move_shell_line() {
  append_once "$1" "$3"
  if [ -f "$2" ] && grep -qxF -- "$1" "$2"; then
    local tmp
    tmp=$(mktemp)
    grep -vxF -- "$1" "$2" > "$tmp" || true
    cat "$tmp" > "$2"
    rm -f "$tmp"
  fi
}

# The settings helpers below only write what isn't there yet, so a re-run keeps the user's
# changes. OVERWRITE_SETTINGS=1 (or answering yes in overwrite_settings_consent) makes them
# write the repo's defaults again.
overwrite_settings() { [ "${OVERWRITE_SETTINGS:-0}" = 1 ]; }

# seed_file SRC DEST: copy SRC to DEST unless DEST exists.
seed_file() {
  if overwrite_settings || [ ! -e "$2" ]; then cp "$1" "$2"; fi
}

# git_config_once KEY VALUE: set a global Git value unless it's set.
git_config_once() {
  if overwrite_settings || ! git config --global --get "$1" >/dev/null; then
    git config --global "$1" "$2"
  fi
}

# defaults_once [-currentHost] DOMAIN KEY -TYPE VALUE: write a macOS preference unless it's set.
defaults_once() {
  local host=()
  if [ "$1" = -currentHost ]; then host=(-currentHost); shift; fi
  if overwrite_settings || ! defaults "${host[@]}" read "$1" "$2" >/dev/null 2>&1; then
    defaults "${host[@]}" write "$@"
  fi
}

# Asked by setup.sh up front, only on a re-run (~/.git_templates/HEAD is left by
# scripts/common/git.sh) and only with someone at the keyboard. Setting OVERWRITE_SETTINGS
# (to 0 or 1) answers it without asking.
overwrite_settings_consent() {
  [ -z "${OVERWRITE_SETTINGS:-}" ] || return 0
  OVERWRITE_SETTINGS=0
  if [ -e ~/.git_templates/HEAD ] && [ -t 0 ]; then
    echo
    echo "This Mac has been set up with this tool before. Settings you've changed since"
    echo "  (Git settings and aliases, macOS settings, the Dock, the Rectangle and iTerm2"
    echo "  preferences, ~/.irbrc) are kept unless you reset them to this repo's defaults."
    printf "  Reset them? [y/N] "
    local reply=""
    read -r reply || true
    case "$reply" in [yY]|[yY][eE][sS]) OVERWRITE_SETTINGS=1 ;; esac
  fi
}
