#!/usr/bin/env bash
set -euo pipefail

# Mechanical linter for Agent Skills. Needs only bash and POSIX tools; YAML syntax is also checked
# when ruby or python3 with PyYAML is available.
# Usage: bash lint-skill.sh <skill-dir-or-skills-parent-dir>

unset CDPATH
TARGET="${1:-.}"
ERRORS=0
WARNINGS=0

err()  { printf '  [ERROR] %s\n' "$1"; ERRORS=$((ERRORS + 1)); }
warn() { printf '  [WARN]  %s\n' "$1"; WARNINGS=$((WARNINGS + 1)); }
ok()   { printf '  [OK]    %s\n' "$1"; }

# Drop fenced code blocks (stdin -> stdout). Tracks fence char (` or ~) and length (>=3),
# including indented fences and fences that open on a list-item line.
strip_fences() {
  awk '
    BEGIN { in_fence = 0; fchar = ""; flen = 0 }
    {
      if (!in_fence) {
        # "```+" rather than "`{3,}": older mawk does not support intervals
        if (match($0, /^[[:space:]]*(([-*+]|[0-9]+[.)])[[:space:]]+)?(```+|~~~+)/) \
            && !(substr($0, RLENGTH, 1) == "`" && index(substr($0, RLENGTH + 1), "`"))) {
          seq = substr($0, RSTART, RLENGTH)
          sub(/^[^`~]+/, "", seq)
          fchar = substr(seq, 1, 1)
          flen = length(seq)
          in_fence = 1
          next
        }
        print
      } else {
        if (match($0, /^[[:space:]]*(```+|~~~+)[[:space:]]*$/)) {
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
  '
}

# Drop CommonMark inline code spans, matching exact backtick-run length so ``a `b` c`` works.
strip_spans() {
  awk '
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
  '
}

# Count shouted words in prose (stdin).
count_shouting() {
  awk '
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
  '
}

# Print vendor model slugs found in stdin, modern and legacy, one per line.
find_slugs() {
  awk '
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
  '
}

# Report file pointers in one markdown file that do not resolve.
# Usage: check_pointers <skill-root> <file relative to root> <raw text>
check_pointers() {
  local root="$1" rel="$2" raw="$3"
  local no_code base_dir links raw_link path_part p broken=0
  no_code="$(printf '%s\n' "$raw" | strip_fences)"
  base_dir="$(dirname -- "$root/$rel")"

  # Markdown links resolve from the file that contains them (ignores code, #anchors, ?queries, titles)
  links="$(printf '%s\n' "$no_code" | strip_spans | grep -Eo '\]\([^)[:space:]]+([[:space:]]+"[^"]*")?\)' | sed -E 's/^\]\(//; s/\)$//; s/[[:space:]].*$//' || true)"
  while IFS= read -r raw_link; do
    case "$raw_link" in
      ''|http://*|https://*|mailto:*|file://*|skill://*|'#'*) continue ;;
      *[\<\{\$]*) continue ;; # placeholders; <skill-dir>/ paths are checked below
    esac
    path_part="${raw_link%%#*}"
    path_part="${path_part%%\?*}"
    [ -z "$path_part" ] && continue
    if [ ! -e "$base_dir/$path_part" ]; then
      err "Broken relative link in $rel: $raw_link"
      broken=1
    fi
  done < <(printf '%s\n' "$links")

  # <skill-dir>/ paths always mean this skill, including inside code blocks. Skip placeholders and globs.
  while IFS= read -r p; do
    p="${p#*/}"
    p="${p%%#*}"
    case "$p" in ''|*[\<\*\{\$]*) continue ;; esac
    if [ ! -e "$root/$p" ]; then
      err "Missing file in $rel: <skill-dir>/$p"
      broken=1
    fi
  done < <(printf '%s\n' "$raw" | grep -Eo '(<skill-dir>|\$\{CLAUDE_SKILL_DIR\})/[^][:space:]`"'\''(),;]*' | sed 's/[.:]*$//' | LC_ALL=C sort -u || true)

  # Bare paths in inline code can also mean the user's repo, so only warn. In reference files that
  # is the usual meaning of scripts/ and assets/, so check just references/ there.
  local dirs='references|scripts|assets'
  [ "$rel" != "SKILL.md" ] && dirs='references'
  while IFS= read -r p; do
    [ -z "$p" ] && continue
    if [ ! -e "$root/$p" ]; then
      warn "Path in $rel not found in this skill: $p"
      broken=1
    fi
  done < <(printf '%s\n' "$no_code" | grep -Eo '`[^`]+`' | tr -d '`' | tr -s '[:space:]' '\n' | sed -E 's|^\./||; s/#.*$//' | grep -E "^($dirs)/[A-Za-z0-9_./-]*[A-Za-z0-9_]$" | LC_ALL=C sort -u || true)

  [ "$broken" -eq 0 ] && ok "file pointers resolve in $rel"
  return 0
}

# Print the syntax error in YAML read from stdin, if any. Line numbers count from the opening ---.
if command -v ruby > /dev/null 2>&1 && ruby -ryaml -e 1 > /dev/null 2>&1; then
  yaml_syntax_error() {
    ruby -EUTF-8:UTF-8 -ryaml -e '
      begin
        YAML.parse(STDIN.read)
      rescue Psych::SyntaxError => e
        puts "#{[e.problem, e.context].compact.join(" ")} (line #{e.line + 1})"
      end'
  }
elif command -v python3 > /dev/null 2>&1 && python3 -I -c 'import yaml' > /dev/null 2>&1; then
  yaml_syntax_error() {
    python3 -I -c '
import sys, yaml
try:
    yaml.compose(sys.stdin.buffer.read())
except yaml.YAMLError as e:
    mark = getattr(e, "problem_mark", None)
    where = " (line %d)" % (mark.line + 2) if mark else ""
    print((getattr(e, "problem", None) or "unreadable") + where)'
  }
else
  yaml_syntax_error() { cat > /dev/null; }
  warn "YAML syntax not checked: install ruby, or python3 with PyYAML"
fi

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
  first_line="${norm%%$'\n'*}"
  if [ "$first_line" != "---" ]; then
    err "SKILL.md must start with YAML frontmatter (---)"
    return
  fi

  # Process substitution, not a pipe (awk exits early, and pipefail would turn the SIGPIPE into a
  # failure) or a here-string (bash 3.2 needs a writable temp dir for those)
  if ! awk 'NR>1 && /^---[[:space:]]*$/ { found=1; exit } END { exit !found }' < <(printf '%s\n' "$norm"); then
    err "SKILL.md frontmatter is missing a closing '---'"
    return
  fi

  local fm
  fm="$(awk 'NR==1{next} /^---[[:space:]]*$/{exit} {print}' < <(printf '%s\n' "$norm"))"

  local yaml_error
  yaml_error="$(printf '%s\n' "$fm" | yaml_syntax_error)"
  if [ -n "$yaml_error" ]; then
    err "Invalid YAML frontmatter: $yaml_error"
  fi

  local fm_name fm_desc fm_disable
  fm_name="$(printf '%s\n' "$fm" | sed -n 's/^name:[[:space:]]*//p' | sed 's/[[:space:]]*#.*//' | head -n 1 | tr -d '"'\''[:space:]')"
  fm_disable="$(printf '%s\n' "$fm" | sed -n 's/^disable-model-invocation:[[:space:]]*//p' | sed 's/[[:space:]]*#.*//' | head -n 1 | tr -d '"'\''[:space:]')"

  # Extract the description, including indented continuation lines and folded/literal blocks
  fm_desc="$(printf '%s\n' "$fm" | awk '
    BEGIN { in_desc = 0; out = "" }
    /^description:[[:space:]]*/ {
      val = $0
      sub(/^description:[[:space:]]*/, "", val)
      if (val !~ /^[|>][-+]?[[:space:]]*(#.*)?$/) out = val
      in_desc = 1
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
    if [ "$fm_disable" != "true" ] && ! printf '%s' "$fm_desc" | grep -Eqi 'use (this skill )?when|use for|use after|use before|trigger|when the user'; then
      warn "Model-invoked skill description lacks an explicit 'Use when...' trigger clause"
    elif [ "$fm_disable" = "true" ] && printf '%s' "$fm_desc" | grep -Eqi 'use when|when the user'; then
      warn "User-invoked skill description includes a model trigger clause ('Use when...'); keep it a concise human summary"
    fi
    ok "description present ($desc_len chars)"
  fi

  # Extract body (after closing frontmatter fence), then strip code for prose checks
  local body body_no_code body_prose
  body="$(printf '%s\n' "$norm" | awk 'NR==1{next} !in_body && /^---[[:space:]]*$/{in_body=1; next} in_body{print}')"
  body_no_code="$(printf '%s\n' "$body" | strip_fences)"
  body_prose="$(printf '%s\n' "$body_no_code" | strip_spans)"

  # 2. Body size / sprawl check (measured on full SKILL.md; limits match references/rubric.md)
  local lines words
  lines="$(printf '%s\n' "$norm" | wc -l | tr -d ' ')"
  words="$(printf '%s\n' "$norm" | wc -w | tr -d ' ')"
  if [ "$lines" -gt 130 ] || [ "$words" -gt 1200 ]; then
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

  # 4. File pointers in SKILL.md and each reference file
  local ref
  check_pointers "$abs_dir" "SKILL.md" "$body"
  for ref in "$abs_dir"/references/*.md; do
    [ -f "$ref" ] && check_pointers "$abs_dir" "references/${ref##*/}" "$(tr -d '\r' < "$ref")"
  done

  # 5-6. Shouting and hardcoded model slugs, in SKILL.md and each reference file
  local rel text shout_count slug_hits shouting=0 slugs=0
  for ref in "$abs_dir/SKILL.md" "$abs_dir"/references/*.md; do
    [ -f "$ref" ] || continue
    rel="${ref#"$abs_dir"/}"
    text="$(tr -d '\r' < "$ref")"
    if [ "$rel" = "SKILL.md" ]; then
      shout_count="$(printf '%s\n' "$body_prose" | count_shouting)"
    else
      shout_count="$(printf '%s\n' "$text" | strip_fences | strip_spans | count_shouting)"
    fi
    if [ "${shout_count:-0}" -ge 3 ]; then
      warn "High aggressive-shouting density in $rel ($shout_count occurrences of CRITICAL/MUST/NEVER/ALWAYS/FORBIDDEN/DO NOT); prefer positive phrasing + rationale"
      shouting=1
    fi
    slug_hits="$(printf '%s\n' "$text" | find_slugs)"
    if [ -n "$slug_hits" ]; then
      warn "Hardcoded vendor model slugs in $rel (prefer effort/role tiers): $(printf '%s' "$slug_hits" | tr '\n' ' ')"
      slugs=1
    fi
  done
  [ "$shouting" -eq 0 ] && ok "low shouting density"
  [ "$slugs" -eq 0 ] && ok "no hardcoded vendor model slugs"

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
    [ -f "$candidate" ] && found=1
  done
  if [ "$found" -eq 0 ]; then
    printf 'No SKILL.md found under %s\n' "$TARGET" >&2
    exit 2
  fi
  for candidate in "$TARGET"/*/; do
    lint_one "${candidate%/}"
  done
fi

printf '\nSummary: %d error(s), %d warning(s)\n' "$ERRORS" "$WARNINGS"
[ "$ERRORS" -eq 0 ]
