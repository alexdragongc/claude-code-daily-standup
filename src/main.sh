#!/usr/bin/env bash

# -u: error on unset variables
# -o pipefail: propagate claude's exit code through the pipe (not tee's).
# No -e: we handle errors explicitly below.
set -uo pipefail

WORK_DIR="$(git rev-parse --show-toplevel)"

echo "WORK_DIR: $WORK_DIR"

if [ -f "$WORK_DIR/.env" ]; then
	set -a
	# shellcheck source=../.env
	source "$WORK_DIR/.env"
	set +a
fi

# ------------------------------------------------------------------------------
# Environment variables used as parameters:
#
# ANTHROPIC_API_KEY     - Anthropic API key for Claude Code's calls
#                         Omit if Claude Code is already configured.
# OUTPUT_FILE           - Path for the review output file (optional;
#                         auto-generated when omitted)
# ------------------------------------------------------------------------------


# shellcheck source=.github/scripts/pr-reviews/file-utils.sh
source "${WORK_DIR}/src/file-utils.sh"
OUTPUT_FILE="${OUTPUT_FILE:-$(
	make_local_tmp_output_file \
		"claude-code-standup" \
		"claude-output.md"
)}"
OUTPUT_DIR=$(dirname "$OUTPUT_FILE")

claude --version

PROMPT_FILE="${OUTPUT_DIR}/claude-prompt.md"
{
	cat <<PROMPT_EOF

Gather my Github activity from yesterday, and write my daily standup report.




PROMPT_EOF
} >"$PROMPT_FILE"

claude -p \
	--model sonnet \
	--max-turns 25 \
	<"$PROMPT_FILE" 2>&1 | tee "$OUTPUT_FILE"

CLAUDE_EXIT=$?

if grep -q "Reached max turns" "$OUTPUT_FILE"; then
	printf "Claude Code reached max turns without completing the review" >&2
	exit 1
fi

if [ "$CLAUDE_EXIT" -ne 0 ]; then
	exit "$CLAUDE_EXIT"
fi
