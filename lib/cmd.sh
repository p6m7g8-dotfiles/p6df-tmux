# shellcheck shell=bash
######################################################################
#<
#
# Function: p6df::modules::tmux::cmd(...)
#
#  Args:
#	... - 
#
#>
######################################################################
p6df::modules::tmux::cmd() {
  shift 0

  tmux "$@"
  local rc=$?

  # pass tmux's exit status through to the caller
  return $rc
}
