#!/usr/bin/env bash
#
# sudo for setup.sh: ask for the password once at the start, and keep it cached for the
# whole run only if the user says so.
#
# macOS's sudo forgets the password 5 minutes after it was last used. A few installs need
# admin rights later in the run (casks with a .pkg installer, such as zoom and temurin@25,
# and java-openjdk's link into /Library/Java), so without a keep-alive they stop and ask
# for the password again. A keep-alive is a background loop that runs `sudo -n true` once
# a minute, so setup holds admin rights for the whole run. That's why it's opt-in, off by
# default, and said out loud: when setup.sh exits, the loop stops and sudo forgets the
# password (sudo -k).
#
# SUDO_KEEPALIVE=1 turns it on without asking; SUDO_KEEPALIVE=0 leaves it off without
# asking. With no terminal, or when sudo needs no password, nothing is asked.

SUDO_PASSWORDLESS=0
SUDO_KEEPALIVE_PID=""

# Ask for the password now, so the start of the run doesn't stop for it.
sudo_init() {
  sudo -K
  if sudo -n true 2>/dev/null; then
    SUDO_PASSWORDLESS=1   # e.g. NOPASSWD in sudoers: nothing to cache or keep alive
  else
    echo "Setup needs your password for admin steps (Homebrew, some app installers)."
    sudo true
  fi
}

# Read a [y/N] answer from stdin; return 0 for yes, 1 for anything else.
_sudo_ask() {
  local reply=""
  read -r reply || true
  case "$reply" in [yY]|[yY][eE][sS]) return 0 ;; *) return 1 ;; esac
}

sudo_keepalive_consent() {
  if (( SUDO_PASSWORDLESS == 1 )); then return 0; fi
  case "${SUDO_KEEPALIVE:-}" in
    1) ;;
    0) return 0 ;;
    *)
      if [ ! -t 0 ]; then return 0; fi
      echo
      echo "Optional: keep your password cached for the whole run (off by default)"
      echo "  sudo forgets your password 5 minutes after it was last used. Some installs"
      echo "  later in the run need admin rights (Zoom, Temurin and other apps with a .pkg"
      echo "  installer), so setup will stop and ask you for it again."
      echo "  If you say yes, setup refreshes sudo's cached password once a minute until it"
      echo "  finishes, then makes sudo forget it. Until then, anything you run in this"
      echo "  terminal can use sudo without asking."
      printf "  Keep the password cached so setup runs unattended? [y/N] "
      if ! _sudo_ask; then
        echo "  OK: setup will ask for your password again when it needs it."
        return 0
      fi
      ;;
  esac
  sudo_keepalive_start
}

sudo_keepalive_start() {
  # Ask again if the password expired while the prompts were open.
  sudo -v || return 0
  local parent=$$
  ( while kill -0 "$parent" 2>/dev/null; do sudo -n true 2>/dev/null; sleep 60; done ) \
    >/dev/null 2>&1 &
  SUDO_KEEPALIVE_PID=$!
  trap sudo_keepalive_stop EXIT
  echo "  Keeping sudo's password cached until setup finishes."
}

sudo_keepalive_stop() {
  if [ -z "$SUDO_KEEPALIVE_PID" ]; then return 0; fi
  kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
  SUDO_KEEPALIVE_PID=""
  sudo -k
  echo "Stopped keeping sudo's password cached; sudo has forgotten it."
}
