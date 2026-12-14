echo
echo "Installing Ruby tools and latest Ruby"
# Don't stop if a Ruby tool fails
set +e
brew install rbenv
seed_file "${MY_DIR}/files/.irbrc" ~/.irbrc   # keeps the user's own
brew install readline
# Persist rbenv init so future shells get the shims (the eval below only affects this run).
# It goes in ~/.zshrc: ~/.zshenv runs before ~/.zprofile puts Homebrew on the PATH, so `rbenv`
# isn't found there. Earlier runs put it in ~/.zshenv; move it.
move_shell_line 'eval "$(rbenv init - zsh)"' ~/.zshenv ~/.zshrc
eval "$(rbenv init -)"
rbenv install $(rbenv install -l | grep -v - | tail -1) --skip-existing
rbenv global $(rbenv install -l | grep -v - | tail -1)
gem install bundler
rbenv rehash

# guard against pre-installed rubymine
brew install --cask rubymine --force
privacy_note "RubyMine: Settings → Appearance & Behavior → System Settings → Data Sharing (a free license may require it)"
set -e

#source ${MY_DIR}/scripts/common/download-jetbrains-ide-prefs.sh
#pushd ~/workspace/jetbrains-ide-prefs/cli
#./bin/ide_prefs install --ide=rubymine
#popd

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke rbenv 'rbenv --version'
# A new terminal's shell, started without this run's PATH, should have rbenv's shims set up.
smoke rbenv-init 'env -i HOME="$HOME" TERM=dumb zsh -lic "typeset -f rbenv >/dev/null"'
smoke readline 'brew list --formula readline'
smoke bundler 'bundle --version'
smoke_app rubymine RubyMine
