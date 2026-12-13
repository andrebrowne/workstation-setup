echo
echo "Installing most recent version of NodeJS"

# Don't stop if Node fails
set +e
brew install node

# Node 25 stopped bundling Corepack. For pnpm, use the pnpm opt-in (./setup.sh pnpm).

# The legacy global toolchain below (Yeoman/Webpack/Grunt/Gulp) is dated; modern
# projects lean on Vite/esbuild and per-project dev dependencies. Uncomment if wanted.
# npm install --global yo
# npm install --global webpack
# npm install --global grunt-cli
# npm install --global gulp-cli
set -e

# For the WebStorm IDE, which this opt-in used to install, use the webstorm opt-in.

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke node 'node --version'
