#!/usr/bin/env bash
# Zero-dependency repo scanner & before/after scoreboard generator for /overhaul.
# Usage: bash scripts/scan.sh [target-dir] <out-dir>
set -euo pipefail
unset CDPATH

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  echo "Usage: bash scripts/scan.sh [target-dir] <out-dir>" >&2
  exit 2
fi

if [ "$#" -eq 1 ]; then
  TARGET="."
  OUT_DIR="$1"
else
  TARGET="$1"
  OUT_DIR="$2"
fi

if [ ! -d "$TARGET" ]; then
  echo "Error: target directory not found: $TARGET" >&2
  exit 2
fi

TARGET_ABS="$(cd "$TARGET" && pwd)"
mkdir -p "$OUT_DIR"
OUT_ABS="$(cd "$OUT_DIR" && pwd)"

FILE_LIST="$OUT_ABS/.files.lst"
EXISTING_LIST="$OUT_ABS/.existing.lst"
LOC_MAP="$OUT_ABS/.loc.tsv"
DIR_MAP="$OUT_ABS/.dirs.tsv"
CONFIG_LIST="$OUT_ABS/.configs.lst"
DOC_LIST="$OUT_ABS/.docs.lst"
HOTSPOTS="$OUT_ABS/.hotspots.txt"
CHURN="$OUT_ABS/.churn.tsv"

cleanup() {
  rm -f "$FILE_LIST" "$EXISTING_LIST" "$LOC_MAP" "$DIR_MAP" "$CONFIG_LIST" "$DOC_LIST" "$HOTSPOTS" "$CHURN"
}
trap cleanup EXIT

is_git=0
if git -C "$TARGET_ABS" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  is_git=1
fi

COMMIT="non-git"
if [ "$is_git" -eq 1 ]; then
  COMMIT="$(git -C "$TARGET_ABS" rev-parse --short HEAD 2>/dev/null || echo "unborn")"
fi

if [ "$is_git" -eq 1 ]; then
  git -C "$TARGET_ABS" -c core.quotepath=false ls-files -co --exclude-standard | LC_ALL=C sort -u > "$FILE_LIST"
else
  (cd "$TARGET_ABS" && find . -type f \
    -not -path '*/.git/*' \
    -not -path '*/node_modules/*' \
    -not -path '*/dist/*' \
    -not -path '*/build/*' \
    -not -path '*/.overhaul/*' \
    -not -path '*/target/*' \
    -not -path '*/.venv/*' \
    -not -path '*/__pycache__/*' \
    | sed 's|^\./||' | LC_ALL=C sort -u) > "$FILE_LIST"
fi

# Filter out non-existent (deleted-in-worktree), symlinked, and .overhaul files
: > "$EXISTING_LIST"
while IFS= read -r f; do
  [ -z "$f" ] && continue
  case "$f" in
    .overhaul/*|*/.overhaul/*) continue ;;
  esac
  if [ -f "$TARGET_ABS/$f" ] && [ ! -L "$TARGET_ABS/$f" ]; then
    printf '%s\n' "$f" >> "$EXISTING_LIST"
  fi
done < "$FILE_LIST"

# pip requirements: requirements*.txt anywhere, or any .txt in a requirements/ folder outside docs
is_requirements() {
  case "${1##*/}" in
    requirements*.txt) return 0 ;;
  esac
  case "$1" in
    docs/*|*/docs/*) return 1 ;;
    requirements/*.txt|*/requirements/*.txt) return 0 ;;
    *) return 1 ;;
  esac
}

is_doc() {
  is_requirements "$1" && return 1
  case "$1" in
    *.md|*.mdx|*.rst|*.txt|*.adoc) return 0 ;;
    *) return 1 ;;
  esac
}

is_config_or_ci() {
  local b="${1##*/}"
  is_requirements "$1" && return 0
  case "$1" in
    .github/workflows/*|*/.github/workflows/*|.gitlab-ci.yml) return 0 ;;
  esac
  case "$b" in
    Dockerfile*|docker-compose*|Makefile|justfile|flake.nix|wrangler.*|tsconfig*.json|*.config.js|*.config.ts|*.config.mjs|*.config.cjs|.eslintrc*|.prettierrc*|biome.json|ruff.toml|pyproject.toml|Cargo.toml|go.mod|package.json) return 0 ;;
    *) return 1 ;;
  esac
}

is_test() {
  case "$1" in
    *.test.*|*.spec.*|*_test.*|*_spec.*|test_*.*|*/test_*.*|test/*|*/test/*|tests/*|*/tests/*|spec/*|*/spec/*|__tests__/*|*/__tests__/*) return 0 ;;
    *) return 1 ;;
  esac
}

is_code() {
  case "$1" in
    *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs|*.py|*.rs|*.go|*.rb|*.java|*.kt|*.swift|*.c|*.h|*.cc|*.cpp|*.hpp|*.cs|*.php|*.ex|*.exs|*.sh|*.bash|*.zsh|*.sql|*.astro|*.svelte|*.vue|*.css|*.scss|*.html|*.graphql|*.gql|*.proto|*.tf|*.nix) return 0 ;;
    *) return 1 ;;
  esac
}

tracked_files=0
code_files=0
code_loc=0
test_files=0
test_loc=0
doc_files=0
doc_words=0
config_ci_files=0

: > "$LOC_MAP"
: > "$DIR_MAP"
: > "$CONFIG_LIST"
: > "$DOC_LIST"

while IFS= read -r f; do
  tracked_files=$((tracked_files + 1))
  full="$TARGET_ABS/$f"

  if is_config_or_ci "$f"; then
    config_ci_files=$((config_ci_files + 1))
    printf '%s\n' "$f" >> "$CONFIG_LIST"
  fi

  if is_doc "$f"; then
    doc_files=$((doc_files + 1))
    w=$(wc -w < "$full" | tr -d ' ')
    doc_words=$((doc_words + w))
    printf '%s\t%s\n' "$w" "$f" >> "$DOC_LIST"
    continue
  fi

  if is_code "$f"; then
    l=$(wc -l < "$full" | tr -d ' ')
    top="${f%%/*}"
    [ "$top" = "$f" ] && top="(root)"
    printf '%s\t%s\n' "$top" "$l" >> "$DIR_MAP"
    printf '%s\t%s\n' "$f" "$l" >> "$LOC_MAP"
    if is_test "$f"; then
      test_files=$((test_files + 1))
      test_loc=$((test_loc + l))
    else
      code_files=$((code_files + 1))
      code_loc=$((code_loc + l))
    fi
  fi
done < "$EXISTING_LIST"

# Dependency & script counts across all discovered manifests (supports monorepos)
manifest_deps=0
package_scripts=0
JS_BIN=""
if command -v bun >/dev/null 2>&1; then
  JS_BIN="bun"
elif command -v node >/dev/null 2>&1; then
  JS_BIN="node"
fi

while IFS= read -r mf; do
  [ -z "$mf" ] && continue
  full="$TARGET_ABS/$mf"
  base="${mf##*/}"
  if is_requirements "$mf"; then
    # Skip blanks, comments, and pip options (-r, -e, --hash continuations)
    r_deps=$(awk '{sub(/\r$/, "")} NF && $1 !~ /^[#-]/ {c++} END{print c+0}' "$full")
    manifest_deps=$((manifest_deps + r_deps))
    continue
  fi
  case "$base" in
    package.json)
      if [ -n "$JS_BIN" ]; then
        counts="$("$JS_BIN" -e '
          const fs = require("fs");
          const isObj = (v) => typeof v === "object" && v !== null && !Array.isArray(v);
          const p = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
          const d = (isObj(p.dependencies) ? Object.keys(p.dependencies).length : 0)
                  + (isObj(p.devDependencies) ? Object.keys(p.devDependencies).length : 0);
          const s = isObj(p.scripts) ? Object.keys(p.scripts).length : 0;
          console.log(d + " " + s);
        ' "$full" 2>/dev/null || echo "0 0")"
        manifest_deps=$((manifest_deps + ${counts%% *}))
        package_scripts=$((package_scripts + ${counts##* }))
      else
        echo "Warning: $mf not counted (needs node or bun)" >&2
      fi
      ;;
    Cargo.toml)
      # Counts [dependencies] keys (including name.workspace = true) and [dependencies.name] tables
      c_deps=$(awk '
        /^\[/ {
          f = ($0 ~ /^\[(target\..*\.)?(dev-|build-)?dependencies\]/)
          if ($0 ~ /^\[(target\..*\.)?(dev-|build-)?dependencies\.[^]]+\]/) c++
          next
        }
        f && /^[A-Za-z0-9_-]+(\.[A-Za-z0-9_-]+)*[[:space:]]*=/ {
          name = $0; sub(/[.=[:space:]].*/, "", name)
          if (name != last) c++
          last = name
        }
        END { print c+0 }
      ' "$full")
      manifest_deps=$((manifest_deps + c_deps))
      ;;
    go.mod)
      g_deps=$(awk '/^require \(/{f=1;next}/^\)/{f=0} /\/\/ indirect/{next} f && NF>=2 && $1 !~ /^\/\//{c++} /^require [A-Za-z0-9]/{c++} END{print c+0}' "$full")
      manifest_deps=$((manifest_deps + g_deps))
      ;;
    pyproject.toml)
      # ponytail: a package in both [project] and [tool.poetry.dependencies] counts twice; dedupe by name if that skews results
      p_deps=$(awk '
        /^\[/ {
          poetry = ($0 ~ /^\[tool\.poetry\.(group\.[^.]+\.|dev-)?dependencies\]/)
          if ($0 ~ /^\[tool\.poetry\.(group\.[^.]+\.|dev-)?dependencies\.[^]]+\]/) c++
          next
        }
        poetry && /^["A-Za-z0-9][^=]*=/ && !/^python[[:space:]]*=/ { c++ }
        /^[[:space:]]*dependencies[[:space:]]*=[[:space:]]*\[/ {
          in_arr=1
          sub(/^[^[]*\[/, "")
        }
        in_arr {
          line=$0
          # Remove each string before looking for the closing bracket: extras like "x[y]" contain one
          while (match(line, /"[^"]+"|\047[^\047]+\047/)) {
            c++
            line = substr(line, 1, RSTART - 1) substr(line, RSTART + RLENGTH)
          }
          if (index(line, "]") > 0) in_arr=0
        }
        END { print c+0 }
      ' "$full")
      manifest_deps=$((manifest_deps + p_deps))
      ;;
  esac
done < "$CONFIG_LIST"

# Write machine-readable scoreboard
cat > "$OUT_ABS/scoreboard.txt" <<EOF
commit=$COMMIT
tracked_files=$tracked_files
code_files=$code_files
code_loc=$code_loc
test_files=$test_files
test_loc=$test_loc
doc_files=$doc_files
doc_words=$doc_words
config_ci_files=$config_ci_files
manifest_deps=$manifest_deps
package_scripts=$package_scripts
EOF

# Churn x LOC hotspots (12 months, non-merge commits; skipped on unborn/non-git repos)
: > "$HOTSPOTS"
if [ "$is_git" -eq 1 ] && [ "$COMMIT" != "unborn" ] && [ -s "$LOC_MAP" ]; then
  if git -C "$TARGET_ABS" -c core.quotepath=false log --relative --no-merges --since="12 months ago" --name-only --pretty=format: -- . 2>/dev/null \
    | awk 'NF { count[$0]++ } END { for (f in count) print f "\t" count[f] }' > "$CHURN"; then
    awk -F'\t' 'NR==FNR { loc[$1]=$2; next } ($1 in loc) { score=$2 * loc[$1]; printf "%d\t%d\t%d\t%s\n", score, $2, loc[$1], $1 }' \
      "$LOC_MAP" "$CHURN" | sort -rn | awk 'NR <= 20' > "$HOTSPOTS" || true
  fi
fi

# Optional local static dead-code scan (never downloads packages)
STATIC_SUMMARY="none detected (no local knip/vulture installed)"
STATIC_LOG="$OUT_ABS/static-scan.log"
: > "$STATIC_LOG"
if [ -x "$TARGET_ABS/node_modules/.bin/knip" ]; then
  if (cd "$TARGET_ABS" && ./node_modules/.bin/knip --no-progress > "$STATIC_LOG" 2>&1); then
    STATIC_SUMMARY="knip: clean (0 findings)"
  else
    lines=$(wc -l < "$STATIC_LOG" | tr -d ' ')
    STATIC_SUMMARY="knip: findings in static-scan.log ($lines lines)"
  fi
elif command -v vulture >/dev/null 2>&1 && find "$TARGET_ABS" -maxdepth 3 \
  -not -path '*/.venv/*' -not -path '*/node_modules/*' -not -path '*/.overhaul/*' -not -path '*/.git/*' \
  -name "*.py" -print -quit | grep -q .; then
  if (cd "$TARGET_ABS" && vulture . --exclude ".venv,node_modules,.overhaul,.git,__pycache__" --min-confidence 80 > "$STATIC_LOG" 2>&1); then
    STATIC_SUMMARY="vulture: clean (0 findings)"
  else
    lines=$(wc -l < "$STATIC_LOG" | tr -d ' ')
    STATIC_SUMMARY="vulture: findings in static-scan.log ($lines lines)"
  fi
fi

# Build compact repo-map.md (use awk NR<=N instead of head to avoid SIGPIPE under pipefail)
{
  echo "# Repo Map ($COMMIT)"
  echo ""
  echo "## Scoreboard"
  echo ""
  echo "| Metric | Value |"
  echo "| --- | ---: |"
  echo "| Tracked files | $tracked_files |"
  echo "| Production code files / LOC | $code_files / $code_loc |"
  echo "| Test files / LOC | $test_files / $test_loc |"
  echo "| Doc files / words (\`wc -w\`) | $doc_files / $doc_words |"
  echo "| Config & CI files | $config_ci_files |"
  echo "| Manifest deps | $manifest_deps |"
  echo "| Package scripts | $package_scripts |"
  echo ""
  echo "## Code LOC by top-level directory"
  echo ""
  if [ -s "$DIR_MAP" ]; then
    echo "| Directory | Files | LOC |"
    echo "| --- | ---: | ---: |"
    awk -F'\t' '{ files[$1]++; loc[$1]+=$2 } END { for (d in loc) printf "%d\t%s\t%d\n", loc[d], d, files[d] }' "$DIR_MAP" \
      | sort -rn | awk -F'\t' 'NR <= 25 { printf "| `%s` | %s | %s |\n", $2, $3, $1 }'
  else
    echo "_No recognized source files._"
  fi
  echo ""
  echo "## Top churn x LOC hotspots (12m)"
  echo ""
  if [ -s "$HOTSPOTS" ]; then
    echo "| Score | Commits | LOC | File |"
    echo "| ---: | ---: | ---: | --- |"
    awk -F'\t' '{ printf "| %s | %s | %s | `%s` |\n", $1, $2, $3, $4 }' "$HOTSPOTS"
  else
    echo "_No git churn data._"
  fi
  echo ""
  echo "## Largest docs (top 15 by words)"
  echo ""
  if [ -s "$DOC_LIST" ]; then
    sort -rn "$DOC_LIST" | awk -F'\t' 'NR <= 15 { printf "- %s words: `%s`\n", $1, $2 }'
  else
    echo "_None._"
  fi
  echo ""
  echo "## Configs and CI (up to 30)"
  echo ""
  if [ -s "$CONFIG_LIST" ]; then
    awk 'NR <= 30 { printf "- `%s`\n", $0 }' "$CONFIG_LIST"
  else
    echo "_None._"
  fi
  echo ""
  echo "## Local static dead-code scan"
  echo ""
  echo "- $STATIC_SUMMARY"
  if [ -s "$STATIC_LOG" ]; then
    echo ""
    echo '```text'
    awk 'NR <= 40' "$STATIC_LOG"
    echo '```'
  fi
} > "$OUT_ABS/repo-map.md"

echo "Wrote $OUT_ABS/scoreboard.txt and $OUT_ABS/repo-map.md"
