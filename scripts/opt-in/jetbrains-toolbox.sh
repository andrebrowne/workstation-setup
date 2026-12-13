echo
echo "Installing JetBrains Toolbox"

# JetBrains Toolbox: installs, updates and rolls back the JetBrains IDEs (IntelliJ IDEA,
# WebStorm, PyCharm, ...). Install an IDE from Toolbox *or* from its opt-in (intellij,
# webstorm, pycharm), not both: Toolbox doesn't manage the copies Homebrew installs.
# Toolbox sends usage statistics only if you agree to it in the app.
# Don't stop if JetBrains Toolbox fails
set +e
brew install --cask jetbrains-toolbox --force # guard against pre-installed jetbrains-toolbox
set -e

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke_app jetbrains-toolbox 'JetBrains Toolbox'
