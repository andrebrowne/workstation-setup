#!/usr/bin/env bash
#
# setup.sh:  run the workstation setup
#
# Arguments:
#   - a list of components to install, see scripts/opt-in/ for valid options
#
# Environment variables:
#   - SKIP_ANALYTICS:   Set to 1 to disable all reporting (also disables Homebrew's own analytics)
#   - ENABLE_ANALYTICS: Set to 1 to opt in to anonymous usage reporting without the prompt
#   - SKIP_POST_INSTALL: Set to 1 to skip the optional-steps prompts at the end
#                        (they're still saved to ~/workstation-post-install.sh)
#   - SUDO_KEEPALIVE:   Set to 1 to keep your password cached for the whole run without the
#                        prompt, or 0 to leave it off without the prompt (see scripts/helpers/sudo.sh)
#   - OVERWRITE_SETTINGS: Set to 1 to reset settings and seeded files you've changed to this
#                        repo's defaults, or 0 to keep them, without the re-run prompt
#

# Fail immediately if any errors occur
set -e

MY_DIR="$(dirname "$0")"

# Ask for the password once, up front. Keeping it cached past sudo's 5 minutes is a
# separate opt-in, asked below with the other questions.
source ${MY_DIR}/scripts/helpers/sudo.sh
sudo_init
# clear fails on a dumb or missing TERM (IDE shells, ssh without a tty); that's no reason to stop
clear 2>/dev/null || true

source ${MY_DIR}/scripts/helpers/shell-config.sh
source ${MY_DIR}/scripts/helpers/post-install.sh
source ${MY_DIR}/scripts/helpers/smoke.sh
post_install_init

# A re-run keeps settings the user changed since the first run, unless they ask for a reset.
overwrite_settings_consent

# Privacy-first: our reporting and Homebrew's analytics are both OFF by default, each
# with its own separate opt-in. The prompts happen here, before the long install.
SKIP_ANALYTICS=${SKIP_ANALYTICS:-0}
source ${MY_DIR}/scripts/helpers/telemetry.sh
analytics_consent            # our reporting (PostHog -> pivotalumni)
homebrew_analytics_consent   # Homebrew's own analytics (separate opt-in)
if (( HOMEBREW_ANALYTICS_ENABLED != 1 )); then
    export HOMEBREW_NO_ANALYTICS=1
fi
sudo_keepalive_consent       # keep the password cached for the whole run (separate opt-in)
# Homebrew 7 asks [y/n] before any install that pulls in dependencies, whenever it has a
# terminal. That would stop this run over and over, so it's turned off for the whole run
# (and the optional steps it starts at the end). Your own brew commands still ask.
export HOMEBREW_NO_ASK=1
analytics_event start "$@"

# Note: Homebrew needs to be set up first
source ${MY_DIR}/scripts/common/homebrew.sh

# Install everything else
source ${MY_DIR}/scripts/common/oh-my-zsh.sh
source ${MY_DIR}/scripts/common/editors.sh
source ${MY_DIR}/scripts/common/git.sh
source ${MY_DIR}/scripts/common/git-aliases.sh
source ${MY_DIR}/scripts/common/applications-common.sh
source ${MY_DIR}/scripts/common/developer-utilities.sh
source ${MY_DIR}/scripts/common/unix.sh
source ${MY_DIR}/scripts/common/configuration-osx.sh

# For each command line argument, try executing the corresponding script in opt-in/
for var in "$@"
do
    echo "$var"
    FILE=${MY_DIR}/scripts/opt-in/${var}.sh
    echo "$FILE"
    if [ -f $FILE ]; then
        source ${FILE}
    else
       echo "Warning: $var does not appear to be a valid argument. File $FILE does not exist."
    fi
done

source ${MY_DIR}/scripts/common/finished.sh
analytics_event finish "$@"
