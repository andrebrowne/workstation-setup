echo
echo "Installing Java Development tools"
# Don't stop if a Java tool fails
set +e
brew install --cask intellij-idea --force # guard against pre-installed intellij
privacy_note "IntelliJ IDEA: Settings → Appearance & Behavior → System Settings → Data Sharing (a free license may require it)"
# maven and maven-deluxe both provide `mvn`, so Homebrew can only link one of them.
if brew list --formula maven >/dev/null 2>&1; then
  echo "Skipping maven-deluxe: Homebrew's maven is already installed, and both provide mvn."
  echo "To switch to maven-deluxe: brew uninstall maven && ./setup.sh java-tools"
  MVN_FORMULA=maven
else
  # maven-deluxe (Maven with colored output) lives in a third-party tap. Newer Homebrew refuses
  # tap formulas until they're trusted; asking for this opt-in is the go-ahead to trust this one.
  brew tap jcgay/jcgay
  if brew trust --help >/dev/null 2>&1; then
    brew trust --formula jcgay/jcgay/maven-deluxe
  fi
  brew install jcgay/jcgay/maven-deluxe
  MVN_FORMULA=maven-deluxe
fi
brew install gradle
set -e

#source ${MY_DIR}/scripts/common/download-jetbrains-ide-prefs.sh
#pushd ~/workspace/jetbrains-ide-prefs/cli
#./bin/ide_prefs install --ide=intellij
#popd

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke_app intellij-idea 'IntelliJ IDEA'
smoke "$MVN_FORMULA" 'mvn -v'
smoke gradle 'gradle --version'
