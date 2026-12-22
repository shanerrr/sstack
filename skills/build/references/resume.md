# Resuming a Build

Load this file only when an unfinished `.sstack/build/*/state.md` names the current branch and goal.

1. Re-read the state file and its contract, and check them against `git log <BASE_SHA>..HEAD`.
2. Dirty paths not recorded as pre-existing may be a half-finished slice or new user edits: finish the ones that clearly belong to the current slice and ask about the rest.
3. Continue from the recorded phase and first unchecked slice. If that slice has implementation edits but no recorded failing run, get one before going on: run its test in a scratch copy without the edits.
