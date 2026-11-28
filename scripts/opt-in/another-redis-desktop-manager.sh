# Don't stop if another-redis-desktop-manager fails
set +e

# Another Redis Desktop Manager: open-source (MIT) GUI for Redis, including Redis running
# in a container (see the docker-cli, podman and colima opt-ins). No analytics; it checks
# GitHub for a new release at launch and only downloads one if you say so.
brew install --cask another-redis-desktop-manager

set -e

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke_app another-redis-desktop-manager 'Another Redis Desktop Manager'
