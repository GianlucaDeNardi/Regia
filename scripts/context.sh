#!/usr/bin/env bash
# Tracks whether .claude/context.md is behind the code. Needs only bash and git.
#   start  SessionStart hook: warns if the context is out of date
#   stop   Stop hook: asks for one refresh per session when enough files changed
#   check  prints problems in the context file; exits 1 if there are any
# REGIA_CONTEXT_THRESHOLD: changed files that count as "enough" (default 5, 0 = hooks off)
set -u

FILE=.claude/context.md
MAX_LINES=120
LIMIT=${REGIA_CONTEXT_THRESHOLD:-5}
case $LIMIT in ''|*[!0-9]*) LIMIT=5 ;; esac

# Hooks get CLAUDE_PROJECT_DIR; a command run by the model does not.
if [ -z "${CLAUDE_PROJECT_DIR:-}" ] && [ ! -f "$FILE" ]; then
  CLAUDE_PROJECT_DIR=$(git rev-parse --show-toplevel 2>/dev/null)
fi
cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0

check() {
  [ -f "$FILE" ] || { echo "$FILE does not exist"; return 1; }
  local bad=0 n p hits
  n=$(wc -l < "$FILE" | tr -d ' ')
  if [ "$n" -gt "$MAX_LINES" ]; then echo "too long: $n lines, limit $MAX_LINES"; bad=1; fi
  while IFS= read -r p; do
    [ -e "$p" ] || { echo "path not found: $p"; bad=1; }
  done < <(grep -oE '`[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)+/?`' "$FILE" | tr -d '`' | sort -u)
  hits=$(grep -nE '<[A-Z][^>]*>|`<[^>]+>`' "$FILE" | cut -d: -f1 | tr '\n' ' ')
  if [ -n "$hits" ]; then echo "placeholder left on line: $hits"; bad=1; fi
  # Line numbers only, so a secret is not printed again.
  hits=$(grep -nE 'AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_|sk-[A-Za-z0-9_-]{20,}|xox[abp]-|-----BEGIN [A-Z ]*PRIVATE KEY|([Pp]assword|[Ss]ecret|[Tt]oken|[Aa][Pp][Ii]_?[Kk]ey)["'"'"' ]*[:=] *[^ `]{8,}' "$FILE" | cut -d: -f1 | tr '\n' ' ')
  if [ -n "$hits" ]; then echo "possible secret on line: $hits"; bad=1; fi
  [ "$bad" -eq 0 ] && echo "ok: $n lines"
  return "$bad"
}

if [ "${1:-}" = check ]; then check; exit $?; fi

[ "$LIMIT" -gt 0 ] && [ -f "$FILE" ] || exit 0
GITDIR=$(git rev-parse --absolute-git-dir 2>/dev/null) || exit 0
STATE=$GITDIR/regia
mkdir -p "$STATE" 2>/dev/null || exit 0

git_q() { git -c core.quotePath=false "$@" 2>/dev/null; }
head_or_empty() { git_q rev-parse --verify HEAD || git hash-object -t tree /dev/null; }

# The commit that last touched the context, else HEAD at the last refresh.
base() {
  local b
  b=$(git_q log -1 --format=%H -- "$FILE")
  [ -n "$b" ] || b=$(cat "$STATE/base" 2>/dev/null)
  git_q cat-file -e "${b:-none}" && echo "$b" || head_or_empty
}

# "hash path" for each file that differs from the base. Capped to stay fast.
changed() {
  { git_q diff --name-only --relative "$(base)" --; git_q ls-files --others --exclude-standard; } |
    grep -vE '^(\.claude/context\.md|CLAUDE\.md)$|(^|/)(package-lock\.json|pnpm-lock\.yaml|[^/]*\.lock)$' |
    sort -u | head -n 200 |
    while IFS= read -r p; do
      if [ -f "$p" ]; then echo "$(git hash-object -- "$p" 2>/dev/null) $p"; else echo "deleted $p"; fi
    done
}

# Files changed since the last refresh, leaving out versions already covered by it.
pending_count() {
  if [ -s "$STATE/seen" ]; then changed | grep -vxFf "$STATE/seen" | grep -c .
  else changed | grep -c .; fi
}

stamp() {
  head_or_empty > "$STATE/base"
  changed > "$STATE/seen.tmp" && mv "$STATE/seen.tmp" "$STATE/seen"
  git hash-object -- "$FILE" > "$STATE/hash"
}

refreshed() { [ "$(git hash-object -- "$FILE")" != "$(cat "$STATE/hash" 2>/dev/null)" ]; }
tracked() { [ -n "$(git_q log -1 --format=%H -- "$FILE")" ]; }

INPUT=$(cat)
SESSION=$(printf '%s' "$INPUT" | sed -n 's/.*"session_id" *: *"\([^"]*\)".*/\1/p' | head -n 1)

case "${1:-}" in
  start)
    if [ ! -f "$STATE/hash" ]; then
      # First run here: trust git if the file is committed, otherwise start counting now.
      if tracked; then git hash-object -- "$FILE" > "$STATE/hash"; else stamp; fi
    elif refreshed; then
      # Edited or pulled between sessions: the git base already accounts for commits.
      git hash-object -- "$FILE" > "$STATE/hash"
    fi
    n=$(pending_count)
    if [ "$n" -ge "$LIMIT" ]; then
      echo "regia: $n files changed since $FILE was last refreshed. Where it disagrees with the code, trust the code."
    fi
    ;;
  stop)
    active=no
    printf '%s' "$INPUT" | grep -q '"stop_hook_active" *: *true' && active=yes
    if [ "$active" = yes ]; then
      # This is the end of the refresh we asked for, even if it changed nothing.
      [ "$(cat "$STATE/waiting" 2>/dev/null)" = "$SESSION" ] && { stamp; rm -f "$STATE/waiting"; }
      exit 0
    fi
    rm -f "$STATE/waiting"
    if refreshed; then stamp; exit 0; fi
    [ "$(cat "$STATE/asked" 2>/dev/null)" = "$SESSION" ] && exit 0
    n=$(pending_count)
    [ "$n" -ge "$LIMIT" ] || exit 0
    printf '%s' "$SESSION" > "$STATE/asked"
    printf '%s' "$SESSION" > "$STATE/waiting"
    printf '{"hookSpecificOutput":{"hookEventName":"Stop","additionalContext":"regia: %s files changed since %s was last refreshed. Use the regia:context skill now to refresh it with what this session decided or learned. If nothing lasting changed, leave it as it is. If your last message asked the user something, repeat the question at the end."}}\n' "$n" "$FILE"
    ;;
esac
exit 0
