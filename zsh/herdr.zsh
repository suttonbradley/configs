# herdr-core: when a lost terminal comes back as a fresh shell (WSL shutdown,
# core crash), resume the Claude session it was running. The Claude Code hook
# claude/hc-resume.sh records one per terminal ($HC_TERMINAL_ID survives recovery).
if [[ -n $HC_TERMINAL_ID ]]; then
  _hc_resume_file=${XDG_STATE_HOME:-$HOME/.local/state}/claude-hc-resume/$HC_TERMINAL_ID
  _hc_resume_first=1

  _hc_resume_claude() {
    local first=$_hc_resume_first
    _hc_resume_first=0
    [[ -f $_hc_resume_file ]] || return
    local -a r=("${(@f)$(<$_hc_resume_file)}") # session id, cwd, pid, boot id
    # incomplete record (shouldn't happen; the hook writes atomically): drop it, don't guess
    [[ ${#r} -eq 4 && -n ${r[1]} && -d ${r[2]} ]] || { rm -f $_hc_resume_file; return }
    # still running (e.g. suspended with ctrl+z): leave it alone
    [[ ${r[4]} == $(</proc/sys/kernel/random/boot_id) ]] && kill -0 ${r[3]} 2>/dev/null && return
    rm -f $_hc_resume_file
    # only a fresh shell resumes; at a later prompt claude just died here without SessionEnd
    (( first )) && cd ${r[2]} && claude --resume ${r[1]}
  }

  autoload -Uz add-zsh-hook
  add-zsh-hook precmd _hc_resume_claude
fi
