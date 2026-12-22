#!/usr/bin/env bash
# Regression tests for the skill scripts. Usage: bash tests/test-scripts.sh
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LINT="$ROOT/skills/skill-forge/scripts/lint-skill.sh"
SCAN="$ROOT/skills/overhaul/scripts/scan.sh"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
FAILS=0
D='description: "X. Use when y."'

check() { # <label> <expected> <actual>
  if [ "$2" = "$3" ]; then printf 'ok    %s\n' "$1"; else printf 'FAIL  %s: expected [%s], got [%s]\n' "$1" "$2" "$3"; FAILS=$((FAILS + 1)); fi
}

skill() { # <frontmatter after name> <body>; sets $S to a fresh skill folder
  rm -rf "$T/skills"; S="$T/skills/demo"; mkdir -p "$S/references" "$S/scripts"
  echo ok > "$S/references/ok.md"
  { printf -- '---\nname: demo\n'; printf '%b\n' "$1"; printf -- '---\n'; printf '%s\n' "$2"; } > "$S/SKILL.md"
}

lint() { # <label> <expected exit> <expected warnings> [target]
  local out code
  out="$(bash "$LINT" "${4:-$S}" 2>&1)"; code=$?
  check "$1" "exit=$2 warnings=$3" "exit=$code warnings=$(printf '%s\n' "$out" | grep '\[WARN\]' | grep -vc 'YAML syntax not checked')"
}

# YAML: valid
skill "$D\nargument-hint: \"[a: b]\"\nurl: https://x.y/z\nmetadata:\n  type: a" body;  lint "plain valid" 0 0
skill 'description: "X does a thing.\n  Use when y."' body;  lint "quoted value wrapping lines" 0 0
skill 'description: >\n  X: does a thing.\n  Use when y.' body;  lint "folded block" 0 0
skill "description: 'It''s \"x\": é. Use when y.' # note" body;  lint "escaped quotes and unicode" 0 0
LC_ALL=C lint "unicode in C locale" 0 0

# YAML: invalid
if ruby -ryaml -e 1 2>/dev/null || python3 -I -c 'import yaml' 2>/dev/null; then
  while IFS= read -r fm; do
    skill "$fm" body; lint "invalid yaml: $fm" 1 0
  done <<'CASES'
description: Use when x: y
description: "Use when "x" y"
description: "Use when x
description:Use when x
description: `x` use when y
description: @x use when y
description: X use when\n  y: z
description: "X. Use when y."\nargument-hint: [file] [options]
description: "X. Use when y."\nargument-hint: [file
description: "X. Use when y."\nmetadata:\n  a: b: c
description: "X. Use when y."\nstray line
CASES
fi

# File pointers
skill "$D" 'See [r](references/ok.md#a), `references/ok.md`, `<skill-dir>/references/ok.md`.
`<skill-dir>/scripts/<name>.sh` `<skill-dir>/refs/*.md` `references/<topic>.md` `references/`
```
[no](fake.md) `references/fake.md`
```'
echo 'Up [s](../SKILL.md); host repo `scripts/mutate.ts`' > "$S/references/ok.md"
lint "valid pointers and placeholders" 0 0
echo '[x](nope.md)' > "$S/references/ok.md";       lint "broken link in reference" 1 0
skill "$D" 'Run `bash <skill-dir>/scripts/gone.sh`.';  lint "missing <skill-dir> file" 1 0
skill "$D" '`references/gone.md`';                 lint "missing backticked file" 0 1
skill "$D" '`bash scripts/gone.sh <x>` `./scripts/two` `references/gone.md#a`';  lint "missing files in commands" 0 3

skill "$D" '[p]({url}) [s](<skill-dir>/references/ok.md) [a](<references/ok.md>)';  lint "placeholder links" 0 0
skill "$D" '[x](gone.md)';                         lint "broken link in SKILL.md" 1 0
skill "$D" '- ```bash
  [no](fake.md)
  ```
[x](gone.md)';                                     lint "fence opened on a list item" 1 0

# Frontmatter, wording, and policy rules
skill "$D" body; mv "$S" "$T/skills/other";        lint "name differs from folder" 1 0 "$T/skills/other"
skill "$D" body; printf -- '---\nname: demo\n' > "$S/SKILL.md";  lint "no closing ---" 1 0
skill "license: MIT" body;                         lint "no description" 1 0
skill 'description: "Does x."' body;               lint "no trigger clause" 0 1
skill 'description: "X. Use this skill when y."' body;  lint "reworded trigger clause" 0 0
skill "$D\ndisable-model-invocation: true" body;   lint "trigger clause on user-invoked skill" 0 1
skill "$D" 'You MUST x. NEVER y. DO NOT z.';       lint "shouting" 0 1
skill "$D" 'Run `x --model claude-opus-4-5`';      lint "model slug in code" 0 1
skill "$D" body; mkdir "$S/agents"; printf 'policy:\n  allow_implicit_invocation: false\n' > "$S/agents/openai.yaml"
lint "openai.yaml policy mismatch" 1 0
skill "$D" body; mkdir "$S/references/deep"; echo x > "$S/references/deep/a.md";  lint "nested references" 0 1
skill "$D" body; echo 'You MUST x. NEVER y. DO NOT z.' > "$S/references/ok.md";  lint "shouting in reference" 0 1
skill "$D" body; echo 'Avoid `MUST`, `NEVER`, `ALWAYS`.' > "$S/references/ok.md";  lint "quoted shouting in reference" 0 0
skill "$D" body; echo 'Run `x --model claude-opus-4-5`' > "$S/references/ok.md";  lint "model slug in reference" 0 1
skill "$D" 'See [r](references/ok.md)'; awk '{printf "%s\r\n", $0}' "$S/SKILL.md" > "$T/crlf"; mv "$T/crlf" "$S/SKILL.md"
lint "CRLF" 0 0

# Environments
skill "$D" 'See [r](references/ok.md)'
(cd "$T" && export CDPATH=.:/tmp && lint "exported CDPATH" 0 0 skills/demo; exit "$FAILS") || FAILS=$((FAILS + 1))
if command -v sandbox-exec > /dev/null 2>&1; then
  check "read-only sandbox" "0" "$(sandbox-exec -p '(version 1)(allow default)(deny file-write*)(allow file-write* (subpath "/dev"))' bash "$LINT" "$S" > /dev/null 2>&1; echo $?)"
fi

# Folders and sizes
skill "$D" body; mkdir "$T/skills/empty";          lint "folder without SKILL.md" 1 0 "$T/skills"
skill "$D" body; mv "$T/skills" "$T/br[x] y";      lint "glob characters in path" 0 0 "$T/br[x] y"
mkdir "$T/none";                                   lint "no skills at all" 2 0 "$T/none"
skill "$D" "$(yes 'a b' | head -n 126)";           lint "130 lines" 0 0
skill "$D" "$(yes 'a b' | head -n 127)";           lint "131 lines" 0 1
skill "$D" "$(yes 'word word word word' | head -n 8000)";  lint "very large file" 0 1

# scan.sh
scan() { # <label> <expected>; scans $T/repo
  bash "$SCAN" "$T/repo" "$T/out" > /dev/null
  check "$1" "$2" "$(grep -E "^(${3:-doc_files|manifest_deps})=" "$T/out/scoreboard.txt" | tr '\n' ' ')"
}
mkdir -p "$T/repo/requirements" "$T/repo/docs/requirements"
printf '# c\r\na==1 \\\r\n    --hash=sha256:x\r\n\r\n-r b.txt\r\nb\r\n' > "$T/repo/requirements.txt"
echo c > "$T/repo/requirements/base.txt"
echo d > "$T/repo/docs/requirements.txt"
printf 'some prose\nmore prose\n' > "$T/repo/docs/requirements/functional.txt"
scan "requirements files vs prose" "doc_files=1 manifest_deps=4 "

rm -r "$T/repo"; mkdir "$T/repo"; for n in 設計 仕様 概要; do echo x > "$T/repo/$n.md"; done
LC_ALL=en_US.UTF-8 scan "non-English file names" "doc_files=3 " doc_files

rm -r "$T/repo"; mkdir "$T/repo"
printf '[project]\ndependencies = [\n  "a>=1",\n  "b[std]>=1", "c",\n  "d",\n]\nx = ["no"]\n' > "$T/repo/pyproject.toml"
scan "python extras" "manifest_deps=4 " manifest_deps
printf '[package]\nname = "x"\n[dependencies]\na = "1"\nb.workspace = true\nb.optional = true\n[dependencies.c]\nversion = "1"\n[dev-dependencies]\nd = "1"\n' > "$T/repo/pyproject.toml"
mv "$T/repo/pyproject.toml" "$T/repo/Cargo.toml"
scan "cargo tables" "manifest_deps=4 " manifest_deps

rm "$T/repo/Cargo.toml"
printf '[tool.poetry]\nname = "x"\n[tool.poetry.dependencies]\npython = "^3.12"\na = "^1"\n"b.c" = {version = "^1"}\n[tool.poetry.dependencies.d]\nversion = "1"\n[tool.poetry.group.dev.dependencies]\ne = "*"\n[tool.poetry.scripts]\nx = "x:main"\n' > "$T/repo/pyproject.toml"
scan "poetry tables" "manifest_deps=4 " manifest_deps
rm "$T/repo/pyproject.toml"
printf 'module x\n\nrequire (\n\ta.b/c v1.0.0\n\t// note here\n\td.e/f v1.0.0 // indirect\n)\nrequire g.h/i v1.0.0\nrequire j.k/l v1.0.0 // indirect\n' > "$T/repo/go.mod"
scan "go direct requirements only" "manifest_deps=2 " manifest_deps

rm -r "$T/repo"; mkdir -p "$T/repo/spec" "$T/repo/src/test" "$T/repo/latest"
echo x > "$T/repo/spec/a.rb"; echo x > "$T/repo/src/test/B.java"; echo x > "$T/repo/latest/app.js"
scan "test folders" "code_files=1 test_files=2 " "code_files|test_files"

echo
[ "$FAILS" -eq 0 ] && echo "All passed" || { echo "$FAILS failed"; exit 1; }
