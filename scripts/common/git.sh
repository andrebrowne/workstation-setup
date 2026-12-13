echo
echo "Installing Git and associated tools"
brew install git

echo
echo "Setting global Git configurations"
# Set a global Git value only if it isn't set yet, so a re-run keeps whatever the user has
# changed since (git-aliases.sh uses it too).
git_config_once() {
  git config --global --get "$1" >/dev/null || git config --global "$1" "$2"
}
git_config_once core.editor "$(brew --prefix)/bin/vim"
git_config_once transfer.fsckobjects true

mkdir -p ~/.git_templates
git_config_once init.templateDir ~/.git_templates
[ -e ~/.git_templates/HEAD ] || echo "ref: refs/heads/main" > ~/.git_templates/HEAD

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
