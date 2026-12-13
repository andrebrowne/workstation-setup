echo
echo "Installing IntelliJ IDEA"

# JetBrains' Java/Kotlin IDE. Used to come with java, java-openjdk and java-tools; now its
# own opt-in, so those install no IDE. Pair them: ./setup.sh java intellij
# Don't stop if IntelliJ IDEA fails
set +e
brew install --cask intellij-idea --force # guard against pre-installed intellij
privacy_note "IntelliJ IDEA: Settings → Appearance & Behavior → System Settings → Data Sharing (a free license may require it)"
set -e

#source ${MY_DIR}/scripts/common/download-jetbrains-ide-prefs.sh
#pushd ~/workspace/jetbrains-ide-prefs/cli
#./bin/ide_prefs install --ide=intellij
#popd

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke_app intellij-idea 'IntelliJ IDEA'
