#!/bin/bash
# Claude Code status line:
#   model · effort [· fast] [· folder (branch)] · ctx % left before auto-compact · 5h % left [reset] · 7d % left [reset]
# Percentages turn yellow at 30% left or less and red at 20% or less. Reset times and effort are dimmed.
input=$(cat)

# One parse for the shell-side fields: model id and working folder.
{ read -r model_id; read -r dir; } < <(jq -r '(.model.id // ""), (.workspace.current_dir // .cwd // "")' <<<"$input" 2>/dev/null)

# Auto-compact window for this model from settings.json, if numeric ("auto" or missing falls back to the full window).
compact=$(jq -r --arg m "$model_id" '(.modelSettings[$m].autoCompactWindow | numbers) // empty' "$HOME/.claude/settings.json" 2>/dev/null)

# Folder and git branch (short commit when detached); nothing when sitting in $HOME.
place=""
if [[ -n "$dir" && "$dir" != "$HOME" ]]; then
  place=$(basename "$dir")
  (( ${#place} > 24 )) && place="${place:0:21}..."
  branch=$(git --no-optional-locks -C "$dir" symbolic-ref --short -q HEAD 2>/dev/null \
        || git --no-optional-locks -C "$dir" rev-parse --short HEAD 2>/dev/null)
  [[ -n "$branch" ]] && place="$place ($branch)"
fi

out=$(jq -r --arg compact "$compact" --arg place "$place" '
  def dim(s): "\u001b[2m" + s + "\u001b[0m";
  def pct(w): (w.used_percentage // w.utilization // null);
  def left(u): (100 - u) | if . < 0 then 0 else . end | ceil | tostring;
  # percent left: red at 20% or less, yellow at 30% or less
  def num(l): (l | tonumber) as $n
    | if $n <= 20 then "\u001b[31m" + l + "%\u001b[0m"
      elif $n <= 30 then "\u001b[33m" + l + "%\u001b[0m"
      else l + "%" end;
  # reset time: "1:50am", "2am", "Mon 7pm", "Mon 7:30pm"
  def when(w; fmt):
    (w.resets_at // null) as $r
    | if $r == null then ""
      else (if ($r|type) == "number" then $r else ($r | sub("\\.[0-9]+"; "") | sub("\\+00:00$"; "Z") | fromdateiso8601) end)
           | " " + dim("[" + (localtime | strftime(fmt) | sub("^0"; "") | sub(" 0"; " ") | sub(":00"; "")
                              | sub("AM$"; "am") | sub("PM$"; "pm")) + "]")
      end;
  def seg(name; w; fmt):
    if w == null or pct(w) == null then empty
    else name + " " + num(left(pct(w))) + when(w; fmt) end;
  # context left before auto-compact: tokens in the current context / compact window
  def ctx:
    .context_window as $c
    | if $c == null then empty else
        (if $compact != "" then ($compact | tonumber) else ($c.context_window_size // null) end) as $size
        | (($c.current_usage // null) as $u
           | if $u != null then (($u.input_tokens // 0) + ($u.cache_creation_input_tokens // 0) + ($u.cache_read_input_tokens // 0))
             elif $c.used_percentage != null and $c.context_window_size != null then $c.used_percentage * $c.context_window_size / 100
             else null end) as $used
        | if $used == null or $size == null or $size == 0 then empty
          else "ctx " + num(left($used * 100 / $size)) end
      end;
  [ (.model.display_name // "Claude"),
    (if .effort.level then dim(.effort.level) else empty end),
    (if .fast_mode == true then "fast" else empty end),
    (if $place != "" then $place else empty end),
    ctx,
    seg("5h"; .rate_limits.five_hour; "%I:%M%p"),
    seg("7d"; .rate_limits.seven_day; "%a %I:%M%p")
  ] | join(" · ")
' <<<"$input" 2>/dev/null)
echo "${out:-Claude}"
