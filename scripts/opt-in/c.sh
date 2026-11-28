echo
echo "Installing common C development tools and libraries"
# Don't stop if a C tool fails
set +e
brew install ccache
# Universal Ctags: the maintained fork of Exuberant Ctags (the `ctags` formula, last released 2009).
# They conflict, so unlink an old `ctags` left by an earlier run.
brew list --formula ctags &>/dev/null && brew unlink ctags
brew install universal-ctags
brew install cmake
brew install cscope
brew install --cask clion
privacy_note "CLion: Settings → Appearance & Behavior → System Settings → Data Sharing (a free license may require it)"
brew install ninja
set -e

#source ${MY_DIR}/scripts/common/download-jetbrains-ide-prefs.sh
#pushd ~/workspace/jetbrains-ide-prefs/cli
#./bin/ide_prefs install --ide=clion
#popd

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke ccache 'ccache --version'
smoke universal-ctags 'ctags --version | grep -q "Universal Ctags"'
smoke cmake 'cmake --version'
smoke cscope 'cscope -V'
smoke ninja 'ninja --version'
smoke_app clion CLion
