#!/usr/bin/env bash
set -euo pipefail

# Zero-dependency mechanical linter for Agent Skills.
# Usage: bash lint-skill.sh <skill-dir-or-skills-parent-dir>

TARGET="${1:-.}"
ERRORS=0
WARNINGS=0

err()  { printf '  [ERROR] %s\n' "$1"; ERRORS=$((ERRORS + 1)); }
warn() { printf '  [WARN]  %s\n' "$1"; WARNINGS=$((WARNINGS + 1)); }
ok()   { printf '  [OK]    %s\n' "$1"; }

lint_one() {
  local dir="$1"
  local skill_md="$dir/SKILL.md"
  local abs_dir dir_name
  abs_dir="$(cd -- "$dir" && pwd -P)"
  dir_name="$(basename -- "$abs_dir")"

  printf '\n=== %s (%s) ===\n' "$dir_name" "$dir"

  if [ ! -f "$skill_md" ]; then
    err "Missing SKILL.md"
    return
  fi

  # Normalize CRLF line endings for reliable parsing
  local norm
  norm="$(tr -d '\r' < "$skill_md")"

  # 1. Frontmatter presence and closing delimiter check
  local first_line
  first_line="$(printf '%s\n' "$norm" | head -n 1)"
  if [ "$first_line" != "---" ]; then
    err "SKILL.md must start with YAML frontmatter (---)"
    return
  fi

  if ! printf '%s\n' "$norm" | awk 'NR>1 && /^---[[:space:]]*$/ { found=1; exit } END { exit !found }'; then
    err "SKILL.md frontmatter is missing a closing '---'"
    return
  fi

  local fm
  fm="$(printf '%s\n' "$norm" | awk 'NR==1{next} /^---[[:space:]]*$/{exit} {print}')"

  local fm_name fm_desc fm_disable
  fm_name="$(printf '%s\n' "$fm" | sed -n 's/^name:[[:space:]]*//p' | sed 's/[[:space:]]*#.*//' | head -n 1 | tr -d '"'\''[:space:]')"
  fm_disable="$(printf '%s\n' "$fm" | sed -n 's/^disable-model-invocation:[[:space:]]*//p' | sed 's/[[:space:]]*#.*//' | head -n 1 | tr -d '"'\''[:space:]')"

  # Extract single-line, indented next-line, or folded/literal block description
  fm_desc="$(printf '%s\n' "$fm" | awk '
    BEGIN { in_desc = 0; out = "" }
    /^description:[[:space:]]*/ {
      val = $0
      sub(/^description:[[:space:]]*/, "", val)
      if (val == "" || val ~ /^[|>][-+]?[[:space:]]*(#.*)?$/) {
        in_desc = 1
      } else {
        out = val
        exit
      }
      next
    }
    in_desc {
      if ($0 ~ /^[[:space:]]+/ || $0 ~ /^[[:space:]]*$/) {
        line = $0
        sub(/^[[:space:]]+/, "", line)
        if (line != "") {
          out = (out == "" ? line : out " " line)
        }
      } else {
        exit
      }
    }
    END { print out }
  ')"
  # Strip trailing whitespace and matching outer quotes
  fm_desc="$(printf '%s' "$fm_desc" | sed -E 's/[[:space:]]+$//')"
  case "$fm_desc" in
    \"*\") fm_desc="${fm_desc#\"}"; fm_desc="${fm_desc%\"}" ;;
    \'*\') fm_desc="${fm_desc#\'}"; fm_desc="${fm_desc%\'}" ;;
  esac

  if [ -z "$fm_name" ]; then
    err "Frontmatter missing 'name'"
  elif [ "$fm_name" != "$dir_name" ]; then
    err "Frontmatter name '$fm_name' does not match folder name '$dir_name'"
  elif ! printf '%s' "$fm_name" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$'; then
    err "Frontmatter name '$fm_name' must be lowercase kebab-case"
  else
    ok "name='$fm_name'"
  fi

  if [ -z "$fm_desc" ]; then
    err "Frontmatter missing 'description'"
  else
    local desc_len=${#fm_desc}
    if [ "$desc_len" -gt 320 ]; then
      warn "Description is long ($desc_len chars); keep always-loaded trigger pointers tight (<= 320 chars)"
    fi
    if [ "$fm_disable" != "true" ] && ! printf '%s' "$fm_desc" | grep -Eqi 'use when|use for|use after|use before|trigger|when the user'; then
      warn "Model-invoked skill description lacks an explicit 'Use when...' trigger clause"
    elif [ "$fm_disable" = "true" ] && printf '%s' "$fm_desc" | grep -Eqi 'use when|when the user'; then
      warn "User-invoked skill description includes a model trigger clause ('Use when...'); keep it a concise human summary"
    fi
    ok "description present ($desc_len chars)"
  fi

  # Extract body (after closing frontmatter fence) and strip fenced code blocks
  # Tracks fence char (` or ~) and fence length (>=3), including indented fences
  local body body_no_code body_prose
  body="$(printf '%s\n' "$norm" | awk 'NR==1{next} !in_body && /^---[[:space:]]*$/{in_body=1; next} in_body{print}')"
  body_no_code="$(printf '%s\n' "$body" | awk '
    BEGIN { in_fence = 0; fchar = ""; flen = 0 }
    {
      if (!in_fence) {
        if (match($0, /^[[:space:]]*(`{3,}|~{3,})/)) {
          seq = substr($0, RSTART, RLENGTH)
          gsub(/^[[:space:]]+/, "", seq)
          fchar = substr(seq, 1, 1)
          flen = length(seq)
          in_fence = 1
          next
        }
        print
      } else {
        if (match($0, /^[[:space:]]*(`{3,}|~{3,})[[:space:]]*$/)) {
          seq = substr($0, RSTART, RLENGTH)
          gsub(/[[:space:]]+/, "", seq)
          if (substr(seq, 1, 1) == fchar && length(seq) >= flen) {
            in_fence = 0
            fchar = ""
            flen = 0
          }
        }
      }
    }
  ')"
  # Strip CommonMark inline code spans (matching exact backtick-run length so ``a `b` c`` works)
  body_prose="$(printf '%s\n' "$body_no_code" | awk '
    {
      s = $0
      out = ""
      n = length(s)
      i = 1
      while (i <= n) {
        if (substr(s, i, 1) == "`") {
          j = i
          while (j <= n && substr(s, j, 1) == "`") j++
          k = j - i
          # Find next exact run of k backticks
          found = 0
          p = j
          while (p <= n) {
            if (substr(s, p, 1) == "`") {
              q = p
              while (q <= n && substr(s, q, 1) == "`") q++
              if ((q - p) == k) {
                i = q
                found = 1
                break
              }
              p = q
            } else {
              p++
            }
          }
          if (!found) {
            out = out substr(s, i, k)
            i = j
          }
        } else {
          out = out substr(s, i, 1)
          i++
        }
      }
      print out
    }
  ')"

  # 2. Body size / sprawl check (measured on full SKILL.md for context load)
  local lines words
  lines="$(printf '%s\n' "$norm" | wc -l | tr -d ' ')"
  words="$(printf '%s\n' "$norm" | wc -w | tr -d ' ')"
  if [ "$lines" -gt 160 ] || [ "$words" -gt 1600 ]; then
    warn "SKILL.md is large ($lines lines, $words words); consider moving branch-only material into references/"
  else
    ok "concise body ($lines lines, $words words)"
  fi

  # 3. Progressive disclosure depth check (references/ <= 1 level deep)
  if [ -d "$dir/references" ]; then
    local deep_refs
    deep_refs="$(find "$dir/references" -mindepth 2 -type f 2>/dev/null || true)"
    if [ -n "$deep_refs" ]; then
      warn "Nested files under references/ (keep references 1 level deep): $deep_refs"
    else
      ok "references/ depth <= 1"
    fi
  fi

  # 4. Relative link resolution check on prose (handles #anchors, ?queries, and titles; ignores code blocks)
  local links broken=0
  links="$(printf '%s\n' "$body_prose" | grep -Eo '\]\([^)[:space:]]+([[:space:]]+"[^"]*")?\)' | sed -E 's/^\]\(//; s/\)$//; s/[[:space:]].*$//' || true)"
  if [ -n "$links" ]; then
    while IFS= read -r raw_link; do
      [ -z "$raw_link" ] && continue
      case "$raw_link" in
        http://*|https://*|mailto:*|file://*|skill://*|'#'*) continue ;;
      esac
      local path_part
      path_part="${raw_link%%#*}"
      path_part="${path_part%%\?*}"
      [ -z "$path_part" ] && continue
      if [ ! -e "$abs_dir/$path_part" ]; then
        err "Broken relative link in SKILL.md: $raw_link"
        broken=1
      fi
    done <<< "$links"
    [ "$broken" -eq 0 ] && ok "all relative links resolve"
  fi

  # 5. Aggressive shouting / over-triggering check (non-consuming token scan)
  local shout_count
  shout_count="$(printf '%s\n' "$body_prose" | awk '
    BEGIN { count = 0 }
    {
      line = $0
      # Normalize non-word punctuation to spaces while keeping uppercase tokens intact
      gsub(/[^A-Za-z0-9_]+/, " ", line)
      # Count "DO NOT" phrases first and remove them so tokens are not double-counted
      while (match(line, /(^| )DO NOT( |$)/)) {
        count++
        line = substr(line, 1, RSTART - 1) " " substr(line, RSTART + RLENGTH)
      }
      n = split(line, words, / +/)
      for (i = 1; i <= n; i++) {
        if (words[i] == "CRITICAL" || words[i] == "MUST" || words[i] == "NEVER" || words[i] == "ALWAYS" || words[i] == "FORBIDDEN") {
          count++
        }
      }
    }
    END { print count }
  ')"
  if [ "${shout_count:-0}" -ge 3 ]; then
    warn "High aggressive-shouting density ($shout_count occurrences of CRITICAL/MUST/NEVER/ALWAYS/FORBIDDEN/DO NOT); prefer positive phrasing + rationale"
  else
    ok "low shouting density ($shout_count)"
  fi

  # 6. Hardcoded vendor model slug check (modern + legacy slugs, optional suffix)
  local slug_hits
  slug_hits="$(printf '%s\n' "$body_prose" | awk '
    {
      # Pad with spaces so boundary checks do not consume adjacent delimiters
      line = " " $0 " "
      while (match(line, /(^|[^A-Za-z0-9_-])(claude-(3([.-][0-9])?-(opus|sonnet|haiku)|(opus|sonnet|haiku|fable)-[0-9])([a-z0-9.-]*[a-z0-9])?|gpt-[45]([a-z0-9.-]*[a-z0-9])?|gemini-[2-9]([a-z0-9.-]*[a-z0-9])?|o[134](-mini|-preview|-pro)?)([^A-Za-z0-9_-]|$)/)) {
        hit = substr(line, RSTART, RLENGTH)
        gsub(/^[^a-z0-9]+|[^a-z0-9]+$/, "", hit)
        if (hit != "") print hit
        line = substr(line, RSTART + RLENGTH - 1)
      }
    }
  ' || true)"
  if [ -n "$slug_hits" ]; then
    warn "Hardcoded vendor model slugs found (prefer effort/role tiers): $(printf '%s' "$slug_hits" | tr '\n' ' ')"
  else
    ok "no hardcoded vendor model slugs"
  fi

  # 7. agents/openai.yaml parity check (ignoring commented lines)
  local oai="$dir/agents/openai.yaml"
  if [ -f "$oai" ]; then
    local oai_false
    oai_false="$(tr -d '\r' < "$oai" | grep -E '^[[:space:]]*allow_implicit_invocation:[[:space:]]*false([[:space:]]*(#.*)?)?$' || true)"
    if [ "$fm_disable" = "true" ] && [ -z "$oai_false" ]; then
      err "SKILL.md sets disable-model-invocation: true, but agents/openai.yaml lacks allow_implicit_invocation: false"
    elif [ "$fm_disable" != "true" ] && [ -n "$oai_false" ]; then
      err "agents/openai.yaml sets allow_implicit_invocation: false, but SKILL.md omits disable-model-invocation: true"
    else
      ok "agents/openai.yaml invocation policy matches SKILL.md"
    fi
  fi

  # 8. Owner-executable scripts check (umask 027/077 safe)
  if [ -d "$dir/scripts" ]; then
    local non_exec
    non_exec="$(find "$dir/scripts" -maxdepth 1 -type f -name '*.sh' ! -perm -100 2>/dev/null || true)"
    if [ -n "$non_exec" ]; then
      warn "Shell script(s) not marked executable: $non_exec"
    fi
  fi
}

if [ -f "$TARGET/SKILL.md" ]; then
  lint_one "$TARGET"
else
  found=0
  for candidate in "$TARGET"/*/SKILL.md; do
    if [ -f "$candidate" ]; then
      found=1
      lint_one "$(dirname -- "$candidate")"
    fi
  done
  if [ "$found" -eq 0 ]; then
    printf 'No SKILL.md found under %s\n' "$TARGET" >&2
    exit 2
  fi
fi

printf '\nSummary: %d error(s), %d warning(s)\n' "$ERRORS" "$WARNINGS"
[ "$ERRORS" -eq 0 ]
