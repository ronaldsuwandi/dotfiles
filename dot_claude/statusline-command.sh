#!/usr/bin/env bash
input=$(cat)

# One jq call for every field; @sh quotes each value so eval is safe.
eval "$(echo "$input" | jq -r '
  (.context_window.current_usage // {}) as $u
  | (($u.cache_read_input_tokens // 0) + ($u.cache_creation_input_tokens // 0) + ($u.input_tokens // 0)) as $t
  | @sh "cwd=\(.cwd // "")",
    @sh "model_display_name=\(.model.display_name // "")",
    @sh "context_pct=\(.context_window.used_percentage // 0 | floor)",
    @sh "total_cost=\(.cost.total_cost_usd // 0)",
    @sh "cost_color=\(if .rate_limits or (.cost.total_cost_usd // 0) == 0 then "C3" else "C14" end)",
    @sh "tokens_in=\(.context_window.total_input_tokens // 0)",
    @sh "tokens_out=\(.context_window.total_output_tokens // 0)",
    @sh "duration_ms=\(.cost.total_duration_ms // 0)",
    @sh "api_duration_ms=\(.cost.total_api_duration_ms // 0)",
    @sh "lines_added=\(.cost.total_lines_added // 0)",
    @sh "lines_removed=\(.cost.total_lines_removed // 0)",
    @sh "cache_pct=\(if $t > 0 then (($u.cache_read_input_tokens // 0) * 100 / $t | floor) else 0 end)"
')"
total_cost=$(printf "%.2f" "$total_cost")

# --no-optional-locks: don't contend with git commands running in the repo
branch=$(git --no-optional-locks -C "$cwd" branch --show-current 2>/dev/null)

cwd_display="${cwd/#$HOME/~}"
[ "${#cwd_display}" -gt 40 ] && cwd_display="…${cwd_display: -39}"

# Colors
R='\033[0m'
C2='\033[38;2;65;72;104m'
C3='\033[38;2;192;202;245m'
C4='\033[38;2;136;136;180m'
C5='\033[38;2;187;154;247m'
C6='\033[38;2;140;194;74m'
C7='\033[38;2;224;175;104m'
C9='\033[38;2;158;206;106m'
C10='\033[38;2;247;118;142m'
C11='\033[38;2;220;200;60m'
C12='\033[38;2;220;60;60m'
C13='\033[38;2;55;55;55m'
C14='\033[1;38;2;255;140;0m'
SEP="${C2} › ${R}"

number() {
  local n=$1
  if [ "$n" -ge 1000000 ]; then printf "%d.%dM" $((n/1000000)) $((n%1000000/100000))
  elif [ "$n" -ge 1000 ]; then printf "%d.%dk" $((n/1000)) $((n%1000/100))
  else printf "%d" "$n"; fi
}

fmt_dur() {
  local ms=$1; local s=$(( ms/1000 )); local m=$(( s/60 )); local h=$(( m/60 ))
  m=$(( m%60 )); s=$(( s%60 ))
  if [ $h -gt 0 ]; then printf "%dh%02dm" $h $m
  elif [ $m -gt 0 ]; then printf "%dm%02ds" $m $s
  else printf "%ds" $s; fi
}

# bar <pct> <color below 50%> <color at 80%+>; yellow in between
bar() {
  local pct=${1:-0} w=6
  local f=$(( (pct * w + 50) / 100 ))
  [ $f -gt $w ] && f=$w; [ $f -lt 0 ] && f=0
  local c=$2
  [ "$pct" -ge 50 ] && c="${C11}"
  [ "$pct" -ge 80 ] && c=$3
  local s="" i
  for ((i=0; i<f; i++)); do s+="█"; done
  printf "${c}%s${C13}" "$s"
  s=""
  for ((i=f; i<w; i++)); do s+="█"; done
  printf "%s${R}" "$s"
}

# Build output
out="${C3}${cwd_display}${R}"
[ -n "$branch" ] && out+=" ${C4}⎇ ${branch}${R}"
out+="${SEP}${C5}${model_display_name}${R}"
out+="${SEP}${C2}⏱ ${R}${C7}$(fmt_dur "${duration_ms}")${R} ${C2}⧗ $(fmt_dur "${api_duration_ms}")${R}"
out+="${SEP}${C9}+$(number "${lines_added}")${R} ${C10}-$(number "${lines_removed}")${R}"
# Bold orange cost = API billing (rate_limits is only sent for subscriptions, after the first reply)
out2="${!cost_color}\$${total_cost}${R}"
out2+="${SEP}${C3}ctx: ${R}$(bar "${context_pct}" "${C6}" "${C12}") ${C3}${context_pct}%${R}"
out2+="${SEP}${C3}↓$(number "${tokens_in}")${R}"
out2+="${SEP}${C5}↑$(number "${tokens_out}")${R}"
out2+="${SEP}${C3}⚡ ${R}$(bar "${cache_pct}" "${C12}" "${C6}") ${C3}${cache_pct}%${R}"

# shortcut: fixed cutoff, long paths/branches can still get cut off; raise 120 if that happens
if [ "${COLUMNS:-80}" -lt 120 ]; then out+="\n"; else out+="$SEP"; fi

printf "%b" "${out}${out2}"
