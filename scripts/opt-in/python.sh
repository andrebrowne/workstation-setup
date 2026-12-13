echo
echo "Installing Python tools"

# uv: Python package and project manager (replaces pip, pip-tools, pipx, virtualenv and
# pyenv). It installs Python versions on demand (`uv python install`, or the first
# `uv run`/`uv sync` in a project), so no Homebrew Python is needed here. For the PyCharm
# IDE, which this opt-in used to install, use the pycharm opt-in.
#
# uv has no telemetry. Like pip, it tells the package index (PyPI) its own version, your
# Python version and OS in the User-Agent of each download; there's no switch for that.

# Don't stop if uv fails
set +e
brew install uv
set -e

# Checked at the end of the run (scripts/helpers/smoke.sh)
smoke uv 'uv --version'
