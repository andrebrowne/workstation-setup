echo
echo "Installing Meld, a visual diff and merge tool"

# Don't stop if Meld fails
set +e
brew install --cask meld  # the app, plus a `meld` command

# Pointing git at Meld changes every repository's difftool/mergetool, so it's the user's call.
post_install "Use Meld for git difftool and git mergetool?" \
  "git config --global diff.tool meld && git config --global merge.tool meld" \
  "git config --global merge.tool | grep -qx meld"
set -e

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke_app meld Meld
smoke meld 'command -v meld'
