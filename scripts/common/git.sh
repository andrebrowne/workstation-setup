echo
echo "Installing Git and associated tools"
brew install git

echo
echo "Setting global Git configurations"
# Each value is only set if it isn't yet (git_config_once, from scripts/helpers/shell-config.sh),
# so a re-run keeps what the user has changed since.
git_config_once core.editor "$(brew --prefix)/bin/vim"
git_config_once transfer.fsckobjects true

mkdir -p ~/.git_templates
git_config_once init.templateDir ~/.git_templates
# Also tells overwrite_settings_consent that setup has run here before
if overwrite_settings || [ ! -e ~/.git_templates/HEAD ]; then
  echo "ref: refs/heads/main" > ~/.git_templates/HEAD
fi

# Pair-programming commit attribution is an opt-in: ./setup.sh git-mob (or the older git-duet)

echo "Installing git UI tools"
set +e # Optional; don't exit if they fail
brew install --cask gitx
brew install --cask gitup-app
set -e

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke git 'git --version'
smoke_app gitx GitX
smoke_app gitup-app GitUp
