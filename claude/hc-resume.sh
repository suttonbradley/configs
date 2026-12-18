#!/usr/bin/env bash
# Claude Code SessionStart/SessionEnd hook (wired up in ~/.claude/settings.json).
# Inside a herdr-core terminal, remember which Claude session it runs, so
# zsh/herdr.zsh can `claude --resume` it when the terminal comes back as a fresh
# shell (WSL shutdown, core crash). A clean exit forgets it.
#
# herdr-core's own resume (OSC 7577) can't do this here: it's disabled when the
# core runs as root, and Claude Code doesn't emit it anyway.
[[ -n $HC_TERMINAL_ID ]] || exit 0
dir=${XDG_STATE_HOME:-$HOME/.local/state}/claude-hc-resume
file=$dir/$HC_TERMINAL_ID
input=$(cat)
sid=$(jq -r .session_id <<<"$input")

case $(jq -r .hook_event_name <<<"$input") in
SessionStart)
  # claude's own pid (the hook may run under an intermediate sh), so zsh can tell it's still alive
  pid=$PPID
  while [[ $pid -gt 1 && $(</proc/$pid/comm) != claude ]]; do
    pid=$(awk '{print $4}' /proc/$pid/stat)
  done
  ((pid > 1)) || pid=$PPID
  # headless `claude -p` runs (scripts, statusline helpers) aren't worth resuming
  tr '\0' '\n' </proc/$pid/cmdline | grep -qxE -- '-p|--print' && exit 0
  mkdir -p "$dir"
  # temp file + fsync + rename, so a WSL crash leaves the old record or the new one, never half of one
  printf '%s\n' "$sid" "$(jq -r .cwd <<<"$input")" "$pid" "$(</proc/sys/kernel/random/boot_id)" >"$file.tmp.$$"
  sync "$file.tmp.$$" && mv -f "$file.tmp.$$" "$file" && sync "$dir"
  ;;
SessionEnd)
  # a hangup (WSL shutdown, holder loss) also ends the session cleanly, with reason "other":
  # keep the record so the recovered shell resumes it. /exit and ctrl+c give prompt_input_exit.
  [[ $(jq -r .reason <<<"$input") == other ]] && exit 0
  # only forget our own session: /clear ends one and starts the next in the same terminal.
  # fsync the dir so a crash right after a clean exit can't bring the record back.
  [[ $(head -n1 "$file" 2>/dev/null) == "$sid" ]] && rm -f "$file" && sync "$dir"
  ;;
esac
exit 0
