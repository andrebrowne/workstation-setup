# Don't stop if mise fails
set +e

# mise: polyglot runtime/version manager (asdf successor). Can manage node, python,
# ruby, java, and more, so it's an alternative to rbenv/sdkman/etc.
# For Java: `mise use -g java@temurin-25` (global) or `mise use java@temurin-21` (per
# project, pinned in mise.toml). For a single Temurin LTS, the `java` opt-in is simpler.
brew install mise
# Activation hooks the prompt, so it goes in ~/.zshrc: ~/.zshenv runs before ~/.zprofile puts
# Homebrew on the PATH, so `mise` isn't found there. Earlier runs put it in ~/.zshenv; move it.
move_shell_line 'eval "$(mise activate zsh)"' ~/.zshenv ~/.zshrc
# mise reports each install to its version server by default; turn that off.
append_once 'export MISE_USE_VERSIONS_HOST_TRACK=false' ~/.zshenv

set -e

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke mise 'mise --version'
# A new terminal's shell, started without this run's PATH, should have mise activated.
smoke mise-activate 'env -i HOME="$HOME" TERM=dumb zsh -lic "typeset -f _mise_hook >/dev/null"'
smoke mise-telemetry-off '[ "$(mise settings get use_versions_host_track)" = false ]'
