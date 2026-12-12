echo
echo "Installing git-cola, a graphical Git client"

# Don't stop if git-cola fails
set +e
brew install git-cola  # also adds `git cola` and `git dag`
set -e

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke git-cola 'git-cola --version'
