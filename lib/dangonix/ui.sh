# ui.sh: the look of dangonix (docs/design.md 5, "Вивід"). default.nix puts
# it before dangonix.sh in one script; it is the only place that writes
# escape codes. Commands call ui_step, ui_ok, ui_warn, ui_err, ui_hint,
# ui_ask, ui_build/ui_eval and render their text through the jq prelude
# ui_jq_defs.
#
# Each stream (stdout, stderr) has a mode: none (no escape at all), bold
# (NO_COLOR: bold only) or color (the 16 ANSI colors of the terminal):
#   --json, CLAUDECODE, DANGONIX_AGENT       -> none
#   else CLICOLOR_FORCE (set, not 0)         -> color, also in a pipe
#   else not a TTY, or TERM=dumb             -> none
#   else                                     -> color
#   NO_COLOR (set, not empty) turns color into bold.
# OSC 8 links only on a TTY whose mode is not none.

ui_out=none ui_err=none
declare -A ui_o=() ui_e=()
# --color for nvd and color.ui for git: follow stderr.
# shellcheck disable=SC2034  # read in dangonix.sh
ui_color=never
# What a failed nix call wrote on stderr (see ui_build); $$ is the same in
# a subshell, so $(ui_build …) and fail see one file.
ui_nix_log=${TMPDIR:-/tmp}/dangonix-nix-$$.log
# A build on a terminal shows nix-output-monitor's progress (ui_init, D1):
# nom draws on fd 8, the real stderr, and nix's internal-json is kept here.
ui_progress=0
ui_nix_raw=${TMPDIR:-/tmp}/dangonix-nix-$$.json
# The help: line of the next error, when a command knows one.
fail_help=""

# ui_mode <var> <fd>: the mode of a stream. Never inside $(...), which would
# make stdout a pipe.
# shellcheck disable=SC2034  # ui_mode_var is a nameref: it sets the caller's variable
ui_mode() {
  local -n ui_mode_var=$1
  if ((json)) || [ -n "${CLAUDECODE:-}" ] || [ -n "${DANGONIX_AGENT:-}" ]; then
    ui_mode_var=none
    return
  fi
  if [ -n "${CLICOLOR_FORCE:-}" ] && [ "$CLICOLOR_FORCE" != 0 ]; then
    ui_mode_var=color
  elif [ -t "$2" ] && [ "${TERM:-}" != dumb ]; then
    ui_mode_var=color
  else
    ui_mode_var=none
    return
  fi
  [ -z "${NO_COLOR:-}" ] || ui_mode_var=bold
}

# ui_codes <array> <mode> <fd>: the codes of each role for a stream.
ui_codes() {
  local -n ui_codes_var=$1
  local e=$'\e['
  ui_codes_var=(["green"]="" ["yellow"]="" ["red"]="" ["cyan"]="" ["blue"]="" ["dim"]="" ["bold"]="" ["inv"]="" ["reset"]="" ["osc"]="" ["st"]="")
  case $2 in
  color)
    ui_codes_var+=(["green"]="${e}32m" ["yellow"]="${e}33m" ["red"]="${e}31m" ["cyan"]="${e}36m"
      ["blue"]="${e}34m" ["dim"]="${e}2m" ["bold"]="${e}1m" ["inv"]="${e}7m" ["reset"]="${e}0m")
    ;;
  bold) ui_codes_var+=(["bold"]="${e}1m" ["reset"]="${e}0m") ;;
  esac
  if [ "$2" != none ] && [ -t "$3" ]; then
    ui_codes_var+=(["osc"]=$'\e]8;;' ["st"]=$'\e\\')
  fi
}

# The verb of each step (design 5: right-aligned in 10 columns, like cargo).
declare -A ui_verbs=(
  [snapshot]=Saving [import]=Importing [gc-root]=Rooting [preflight]=Checking
  [state]=Editing [build]=Building [diff]=Comparing [activate-host]=Activating
  [activate-home]=Activating [update]=Updating [builds]=Listing [check]=Checking
  [firmware-update]=Flashing [start]=Starting [stop]=Stopping [restart]=Restarting
  [open]=Opening [journal]=Recording
)

# ui_init: after the global flags. A dangonix started by dangonix (the scope
# re-run, the check of update) gets back the caller's NO_COLOR.
ui_init() {
  if [ -n "${DANGONIX_UI_NO_COLOR+x}" ]; then
    if [ -n "$DANGONIX_UI_NO_COLOR" ]; then NO_COLOR=$DANGONIX_UI_NO_COLOR; else unset NO_COLOR; fi
    unset DANGONIX_UI_NO_COLOR
  fi
  ui_mode ui_out 1
  ui_mode ui_err 2
  ui_codes ui_o "$ui_out" 1
  ui_codes ui_e "$ui_err" 2
  # Progress only on a TTY that gets styling: CLICOLOR_FORCE in a pipe has
  # no TTY, NO_COLOR keeps it. fd 8 keeps the TTY before tx_begin points
  # fd 2 at the log, so nom's frames never reach last.log.
  if [ -t 2 ] && [ "$ui_err" != none ]; then
    ui_progress=1
    exec 8>&2
  fi
  if [ "$ui_err" = none ]; then
    # nix and fwupdmgr read NO_COLOR, systemctl and journalctl SYSTEMD_COLORS.
    export DANGONIX_UI_NO_COLOR="${NO_COLOR:-}" NO_COLOR=1 SYSTEMD_COLORS=0
  else
    # shellcheck disable=SC2034  # read in dangonix.sh
    ui_color=always
  fi
  local verbs='{}' step
  for step in "${!ui_verbs[@]}"; do
    verbs=$(jq -c --arg step "$step" --arg verb "${ui_verbs[$step]}" '. + {($step): $verb}' <<<"$verbs")
  done
  ui_jq=$(jq -cn --arg green "${ui_o[green]}" --arg yellow "${ui_o[yellow]}" --arg red "${ui_o[red]}" \
    --arg cyan "${ui_o[cyan]}" --arg blue "${ui_o[blue]}" --arg dim "${ui_o[dim]}" \
    --arg bold "${ui_o[bold]}" --arg inv "${ui_o[inv]}" --arg reset "${ui_o[reset]}" \
    --arg osc "${ui_o[osc]}" --arg st "${ui_o[st]}" --arg host "${HOSTNAME:-}" --arg out "$ui_out" --argjson verbs "$verbs" \
    '$ARGS.named')
}
# shellcheck disable=SC2034  # read in dangonix.sh
ui_jq='{"green":"","yellow":"","red":"","cyan":"","blue":"","dim":"","bold":"","inv":"","reset":"","osc":"","st":"","host":"","out":"none","verbs":{}}'

# The jq prelude of every text a command renders on stdout ($ui: ui_jq).
# shellcheck disable=SC2034  # used by render in dangonix.sh
ui_jq_defs='
  def paint(k): if $ui[k] == "" then . else $ui[k] + . + $ui.reset end;
  def tag: paint("dim");
  def dim: paint("dim");
  def value: paint("bold");
  def good: paint("green");
  def warn: paint("yellow");
  def bad: paint("red");
  def cmd: paint("cyan");
  def up: paint("blue");
  def spaces(n): [range(0; n)] | map(" ") | add // "";
  def pad(n): . + spaces(n - length);
  def lpad(n): spaces(n - length) + .;
  def link: if $ui.osc == "" then . else $ui.osc + "file://" + $ui.host + . + $ui.st + . + $ui.osc + $ui.st end;
  def verb: $ui.verbs[.] // .;
  def badge: if $ui.inv == "" then "DRY" | value else $ui.inv + $ui.yellow + $ui.bold + " DRY " + $ui.reset end;
  # The left bar of a framed result: only with colors on stdout.
  def bar: if $ui.out == "color" then ("│ " | dim) + . else . end;
  def detail: if .name | startswith("activate-") then (.name | ltrimstr("activate-")) + ": " + .detail else .detail end;
  '

# ui_path <path> [<text>]: an OSC 8 link on stderr, else the text.
ui_path() {
  if [ -z "${ui_e[osc]}" ]; then
    printf '%s' "${2:-$1}"
  else
    printf '%s' "${ui_e[osc]}file://${HOSTNAME:-}$1${ui_e[st]}${2:-$1}${ui_e[osc]}${ui_e[st]}"
  fi
}

# ui_step <verb> <detail>: a step starts (stderr).
ui_step() {
  printf '%s%10s%s  %s\n' "${ui_e[cyan]}${ui_e[bold]}" "$1" "${ui_e[reset]}" "$2" >&2
}

# ui_ok <text>: something worked (stderr).
ui_ok() { printf '%s✓%s %s\n' "${ui_e[green]}" "${ui_e[reset]}" "$1" >&2; }

# ui_warn <text>: a warning (stderr).
ui_warn() { printf '%s!%s warning: %s\n' "${ui_e[yellow]}${ui_e[bold]}" "${ui_e[reset]}" "$1" >&2; }

# ui_hint <command>: what to run next (stderr).
ui_hint() { printf '%shelp:%s %s%s%s\n' "${ui_e[cyan]}" "${ui_e[reset]}" "${ui_e[cyan]}" "$1" "${ui_e[reset]}" >&2; }

# ui_ask <question>: the prompt of read -p (it writes to stderr).
ui_ask() { printf '%s?%s %s ' "${ui_e[yellow]}${ui_e[bold]}" "${ui_e[reset]}" "$1"; }

# ui_build <nix command…>: run it with stderr shown as it comes and kept,
# so a failure can point at the source (ui_err). With ui_progress, nix logs
# internal-json, kept in $ui_nix_raw and drawn by nom on fd 8; the status is
# nix's, not nom's. On a failure the text of nix's errors (level 0 msg,
# without escape codes) goes to $ui_nix_log and to stderr (the log).
ui_build() {
  local status=0
  : >"$ui_nix_log"
  if ((ui_progress)); then
    : >"$ui_nix_raw"
    { "$@" --log-format internal-json -v; } 2> >(tee "$ui_nix_raw" | nom --json >&8 2>&8) || status=$?
    wait "$!" 2>/dev/null || true
    if ((status)); then
      sed -n 's/^@nix //p' "$ui_nix_raw" |
        jq -rR 'fromjson? | select(.action == "msg" and .level == 0) | .msg' |
        sed 's/\x1b\[[0-9;]*m//g' >"$ui_nix_log" || true
      cat "$ui_nix_log" >&2
    fi
    : >"$ui_nix_raw"
  else
    { "$@"; } 2> >(tee "$ui_nix_log" >&2) || status=$?
    wait "$!" 2>/dev/null || true
  fi
  ((status)) || : >"$ui_nix_log"
  return "$status"
}

# ui_eval <nix command…>: like ui_build, but stderr is shown afterwards: in
# full on success, its tail on a failure without a source position.
ui_eval() {
  local status=0
  : >"$ui_nix_log"
  "$@" 2>"$ui_nix_log" || status=$?
  if ((status == 0)); then
    cat "$ui_nix_log" >&2
    : >"$ui_nix_log"
  elif [ -z "$(ui_eval_position "$ui_nix_log")" ]; then
    tail -n 40 "$ui_nix_log" >&2
  fi
  return "$status"
}

# ui_eval_position <log>: <file>:<line>:<column> of nix's last error, or
# nothing: the first `at …` after the last `error: …`, else the last `at …`.
ui_eval_position() {
  [ -s "$1" ] || return 0
  awk '/^[[:space:]]*error: ./ { found = 1; after = "" }
    /^[[:space:]]*at .*:[0-9]+:[0-9]+:$/ {
      s = $0; sub(/^[[:space:]]*at /, "", s); sub(/:$/, "", s)
      if (after == "") after = s
      last = s
    }
    END { if (found) print (after != "" ? after : last) }' "$1"
}

# ui_eval_block <log>: nix's error, the file and line in the checkout and a
# ^^^ under the column. Fails when the log has no position.
ui_eval_block() {
  local pos message file rest line col rel abs src tok len gutter
  pos=$(ui_eval_position "$1")
  [ -n "$pos" ] || return 1
  message=$(grep -E '^[[:space:]]*error: .' "$1" | tail -n 1 | sed -E 's/^[[:space:]]*error: //')
  file=${pos%:*:*}
  rest=${pos#"$file":}
  line=${rest%%:*} col=${rest##*:}
  rel=$file abs=$file
  if [[ $file == /nix/store/*-source/* ]]; then
    rel=${file#/nix/store/*-source/}
    if [ -n "${flake:-}" ] && [ -f "$flake/$rel" ]; then abs=$flake/$rel; else rel=$file; fi
  fi
  printf '  %serror:%s %s\n' "${ui_e[red]}${ui_e[bold]}" "${ui_e[reset]}" "$message" >&2
  printf '  %s-->%s %s\n' "${ui_e[dim]}" "${ui_e[reset]}" "$(ui_path "$abs" "$rel:$line:$col")" >&2
  if [ -f "$abs" ] && src=$(sed -n "${line}p" "$abs") && [ -n "$src" ]; then
    tok=${src:col-1}
    tok=${tok%%[^A-Za-z0-9_\'.-]*}
    len=${#tok}
    ((len)) || len=1
    gutter=$(printf '%*s' "${#line}" '')
    printf '  %s%s |%s\n' "${ui_e[dim]}" "$gutter" "${ui_e[reset]}" >&2
    printf '  %s%s |%s %s\n' "${ui_e[dim]}" "$line" "${ui_e[reset]}" "$src" >&2
    printf '  %s%s |%s %*s%s%s%s\n' "${ui_e[dim]}" "$gutter" "${ui_e[reset]}" "$((col - 1))" '' \
      "${ui_e[red]}" "$(printf '%*s' "$len" '' | tr ' ' '^')" "${ui_e[reset]}" >&2
  fi
}

# ui_err <code> <message>: the error form (design 5): the ✗ line, the state
# of the system with the exit code, nix's error at its source, the commands
# left to run (numbered), the log and help:. Reads recovered, manual,
# log_file and fail_help.
ui_err() {
  local code=$1 state i=0 command help=$fail_help
  printf '%s✗ %s%s\n' "${ui_e[red]}${ui_e[bold]}" "$2" "${ui_e[reset]}" >&2
  case $code in
  3) state="the system is half-way" ;;
  1) if [ "$recovered" = true ]; then state="the system is as before"; else state="nothing changed"; fi ;;
  *) state="nothing changed" ;;
  esac
  printf '  %s%s ·%s %sexit %s%s\n' "${ui_e[dim]}" "$state" "${ui_e[reset]}" "${ui_e[bold]}" "$code" "${ui_e[reset]}" >&2
  if ui_eval_block "$ui_nix_log"; then
    help=${help:-dangonix check --fast}
  fi
  if [ "$code" = 3 ]; then
    printf '  recovery failed, finish by hand:\n' >&2
    for command in "${manual[@]}"; do
      i=$((i + 1))
      printf '    %s%d.%s %s%s%s\n' "${ui_e[dim]}" "$i" "${ui_e[reset]}" "${ui_e[cyan]}" "$command" "${ui_e[reset]}" >&2
    done
    help=${help:-dangonix history}
  fi
  if [ -n "${log_file:-}" ]; then
    printf '  %slog:%s %s\n' "${ui_e[dim]}" "${ui_e[reset]}" "$(ui_path "$log_file")" >&2
  fi
  [ -z "$help" ] || ui_hint "$help"
}
