echo
echo "Installing WebStorm"

# JetBrains' JavaScript/TypeScript IDE. Used to come with the node opt-in; now its own
# opt-in, so ./setup.sh node installs Node.js alone. Pair them: ./setup.sh node webstorm
# Don't stop if WebStorm fails
set +e
# guard against preinstalled webstorm
brew install --cask webstorm --force
privacy_note "WebStorm: Settings → Appearance & Behavior → System Settings → Data Sharing (a free license may require it)"
set -e

#source ${MY_DIR}/scripts/common/download-jetbrains-ide-prefs.sh
#pushd ~/workspace/jetbrains-ide-prefs/cli
#./bin/ide_prefs install --ide=webstorm
#popd

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke_app webstorm WebStorm
