echo
echo 'Customizing OS X configuration'

# Each preference is only written if it isn't set yet (defaults_once, from
# scripts/helpers/shell-config.sh), so a re-run keeps what the user has changed since.

# set menu clock
# see http://www.unicode.org/reports/tr35/tr35-31/tr35-dates.html#Date_Format_Patterns
defaults_once com.apple.menuextra.clock "DateFormat" -string 'EEE MMM d  h:mm:ss a'
killall SystemUIServer

# hide the dock
defaults_once com.apple.dock autohide -bool true
killall Dock

# fast key repeat rate, requires reboot to take effect
defaults_once NSGlobalDomain KeyRepeat -int 1
defaults_once NSGlobalDomain InitialKeyRepeat -int 15

# set finder to display full path in title bar
defaults_once com.apple.finder '_FXShowPosixPathInTitle' -bool true

# stop Photos from opening automatically
defaults_once -currentHost com.apple.ImageCapture disableHotPlug -bool true
#to revert use defaults -currentHost delete com.apple.ImageCapture disableHotPlug

# modify appearance of dock: remove standard icons, add the default browser and terminal.
# Only once (or with OVERWRITE_SETTINGS=1): if either is already there, setup has done
# this before and the Dock is the user's now.
command -v dockutil >/dev/null || brew install dockutil
if overwrite_settings || { ! dockutil --find Chromium >/dev/null && ! dockutil --find Ghostty >/dev/null; }; then
  dockutil --list | awk -F\t '{print "dockutil --remove \""$1"\" --no-restart"}' | sh
  dockutil --add /Applications/Chromium.app --no-restart
  dockutil --add /Applications/Ghostty.app
fi

# Force Preference Refresh
killall -u $USER cfprefsd

echo "Configuring Rectangle"
# The shipped prefs already pick the shortcuts and preset the one-time first-launch
# prompts (welcome/shortcut choice, problem apps, macOS tiling), so Rectangle opens to
# just its Accessibility request. An existing plist is left alone (seed_file): it holds the
# user's own Rectangle settings, or this one from an earlier run.
seed_file "${MY_DIR}/files/com.knollsoft.Rectangle.plist" ~/Library/Preferences/com.knollsoft.Rectangle.plist

# Opening an app blocks until it finishes launching, which waits on any dialog
# (Gatekeeper's first-open check, a permission request): with no one to answer it, setup
# hangs. So opening Rectangle and Flycut is offered at the end instead.
post_install "Open Rectangle to finish its setup (it asks for Accessibility access)?" "open -a Rectangle" "pgrep -x Rectangle"
post_install "Open Flycut to finish its setup?" "open -a Flycut" "pgrep -x Flycut"

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke dockutil 'dockutil --version'
