#!/usr/bin/env bash
# Rewrites the commit tally in README.md from the Co-Authored-By lines in
# git history. The table sits between the commit-tally markers.
# Usage: tools/commit_tally.sh [--check]
#   --check  exit 1 if README.md is out of date instead of rewriting it.
set -euo pipefail
cd "$(dirname "$0")/.."

readme=README.md
start='<!-- commit-tally:start -->'
end='<!-- commit-tally:end -->'

# The bot's own tally commits are left out of the total.
total=$(git log --format=%an HEAD | grep -vc 'github-actions\[bot\]' || true)
# Names that refer to the same model. Each commit counts once per model.
aliases='
s/^Gemini 4 Hydrogen \(Google Antigravity\)$/Gemini 4 Neon (Google Antigravity)/
s/^Gemini 4 Neon \((Google|Antigravity)\)$/Gemini 4 Neon (Google Antigravity)/
s/^Codex built-in image generation \(OpenAI\)$/Codex Image Generation (OpenAI)/
'
table=$(
  git log --format='@@%n%B' HEAD \
    | grep -i -e '^@@$' -e '^co-authored-by:' \
    | sed -E 's/^[^:@]*:[[:space:]]*//; s/[[:space:]]*<.*//' \
    | sed -E "$aliases" \
    | awk '$0 == "@@" { delete seen; next } !seen[$0]++' \
    | sort | uniq -c | sort -k1,1nr -k2 \
    | awk -v total="$total" '
        BEGIN { print "| Model | Commits | Share |"; print "|---|---:|---:|" }
        {
          n = $1; $1 = ""; sub(/^ /, "")
          printf "| %s | %d | %.0f%% |\n", $0, n, 100 * n / total
        }'
)

block=$(printf '%s\n\n%s\n\n%s\n%s' "$start" "$table" \
  "_${total} commits in total. A commit can credit more than one model. Updated automatically from the Co-Authored-By lines._" \
  "$end")

new=$(BLOCK="$block" awk -v start="$start" -v end="$end" '
  $0 == start { print ENVIRON["BLOCK"]; skip = 1; next }
  $0 == end   { skip = 0; next }
  !skip       { print }
' "$readme")

if [[ "${1:-}" == "--check" ]]; then
  [[ "$new" == "$(cat "$readme")" ]] && exit 0
  echo "README commit tally is out of date. Run tools/commit_tally.sh." >&2
  exit 1
fi

printf '%s\n' "$new" > "$readme"
