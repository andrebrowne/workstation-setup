echo
echo "Installing the AWS CLI"

# Don't stop if the AWS CLI fails
set +e
brew install awscli

# The AWS CLI adds a session id (a hash of a per-machine id, your terminal and the time)
# to the User-Agent of every request it makes to AWS, unless AWS_CLI_SESSION_ID_DISABLED
# is true; its source calls this telemetry. This setup keeps it off; to turn it back on,
# delete the line from ~/.zshenv. (The User-Agent still names the CLI version, your OS
# and the CLI features in use; there's no switch for that.)
append_once 'export AWS_CLI_SESSION_ID_DISABLED=true' ~/.zshenv
set -e

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke awscli 'aws --version'
smoke aws-telemetry-off '[ "$AWS_CLI_SESSION_ID_DISABLED" = true ]'
