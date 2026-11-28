echo
echo "Installing Wireshark"

# Don't stop if Wireshark fails
set +e
# The app cask (the `wireshark` formula is only the command-line tools). Its installer
# also puts tshark and friends on the PATH and installs ChmodBPF, which lets you capture
# without sudo once you've logged out and back in.
brew install --cask wireshark-app
set -e

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke_app wireshark-app Wireshark
smoke wireshark-app 'tshark --version'
