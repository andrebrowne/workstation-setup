echo
echo "Setting up Git aliases..."
# An older version added alias.gst again on every run: fold those copies into one
[ "$(git config --global --get-all alias.gst | wc -l)" -le 1 ] || git config --global --replace-all alias.gst status
# Each alias is only set if it isn't yet (git_config_once, from scripts/helpers/shell-config.sh), so a re-run keeps
# the user's own definitions.
git_config_once alias.gst status
git_config_once alias.st status
git_config_once alias.di diff
git_config_once alias.co checkout
git_config_once alias.ci commit
git_config_once alias.cp cherry-pick
git_config_once alias.br branch
git_config_once alias.sta stash
git_config_once alias.llog "log --date=local"
git_config_once alias.flog "log --pretty=fuller --decorate"
git_config_once alias.lg "log --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset' --abbrev-commit --date=relative"
git_config_once alias.lol "log --graph --decorate --oneline"
git_config_once alias.lola "log --graph --decorate --oneline --all"
git_config_once alias.blog "log origin/HEAD... --left-right"   # origin/HEAD = the remote's default branch (main, master, …)
git_config_once alias.ds "diff --staged"
git_config_once alias.fixup "commit --fixup"
git_config_once alias.squash "commit --squash"
git_config_once alias.amendit "commit --amend --no-edit"
git_config_once alias.unstage "reset HEAD"
git_config_once alias.rum "rebase origin/HEAD"