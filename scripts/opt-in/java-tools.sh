echo
echo "Installing Java build tools"

# Maven and Gradle. For the IntelliJ IDEA IDE, which this opt-in used to install, use the
# intellij opt-in.

# Don't stop if a Java tool fails
set +e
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

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke "$MVN_FORMULA" 'mvn -v'
smoke gradle 'gradle --version'
