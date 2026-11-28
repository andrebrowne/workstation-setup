# Don't stop if sdkman fails
set +e

# SDKMAN (https://sdkman.io) is not available via Homebrew, so use the official
# installer. Like the Oh My Zsh installer, it adds its own init line to your shell
# rc (e.g. ~/.zshrc); pass rcupdate=false to skip that.
# Use it to switch between several JDKs, e.g. `sdk install java 25.0.4-tem` (see
# `sdk list java` for identifiers). For a single Temurin LTS, the `java` opt-in is simpler.
# The installer refuses the Bash 3.2 that macOS ships, so run it with Homebrew's Bash.
brew install bash
curl -fsSL "https://get.sdkman.io" | "$(brew --prefix)/bin/bash"
echo "Open a new terminal, or run: source \"\$HOME/.sdkman/bin/sdkman-init.sh\", to start using 'sdk'"

set -e

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke sdkman 'source ~/.sdkman/bin/sdkman-init.sh && sdk version'
