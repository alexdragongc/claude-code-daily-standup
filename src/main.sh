#!/usr/bin/env bash

# -u: error on unset variables
# -o pipefail: propagate claude's exit code through the pipe (not tee's).
# No -e: we handle errors explicitly below.
set -uo pipefail

WORK_DIR="$(git rev-parse --show-toplevel)"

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

If I haven't worked yesterday, determine the last day I worked based on my
Github activity, and write the standup report for that day.

## Content

- When linking to issues or pull requests, use the following markdown format:
    # [Issue or PR title](https://github.com/owner/repo/issues/123)
- Instead of just dumping raw activity, describe the goal and intentions
  associated with the activity.
- Distinguish between work done by me and work done by others: I may have simply
  merged a pull request or created an issue, but not necessarily done the work
  myself.

## Writing Style

- For reviews: "reviewed #1, #2, #3"
- For PR: "<pr link>:fixed a bug causing the app to crash when <condition>..."
- For PR: do not link the issue that they're closing, only the PR itself.
- For others: "Misc: triaged bug issues related to <feature>..."


## Formatting

- The target platform to post the report is Slack.
- Slack does support markdown links, so you can use them directly in the output.
- If I worked yesterday, use "Yesterday" as the title.
- If I didn't work yesterday, use the name of the last day I worked as the title.
- Only include the report, do not add any extra comment.

## Example of output format

Good morning everyone!

**Yesterday**

Focused on improving the DragonForge agent loop debugging experience and testing the agent workflow on the sandbox clone.

- Opened and merged [Upload the output files from agent-loop.yml's agent calls]
  (https://github.com/DragonGC-Team/dragonForge/pull/666): added artifact
   uploads to the agent loop workflow so agent run outputs are available for
   debugging.
- Tested the agent workflow end-to-end on my clone repos for DragonForge.
- Investigated a bug where DragonForge fails to open a PR on already existing
  branch for the target issue
  [#660](https://github.com/DragonGC-Team/dragonForge/issues/660)
- For that latter point, the bot's
  [fix PR #667](https://github.com/DragonGC-Team/dragonForge/pull/667) failed to
   address the root cause (updated its prompt instead of the workflow). Closed
   the PR and will debug using the new artifacts.
- Reviewed
  [Added an actual CI](https://github.com/DragonGC-Team/dragonForge/pull/668).
- Misc: I went ahead and deleted 30+ stale branches on DragonGC-Team/dragongc.

**Today**

- Debug [#660](https://github.com/DragonGC-Team/dragonForge/issues/660) using
  the agent run artifacts now available from yesterday's workflow improvement.
- Follow up on PR #668 CI integration if needed.

PROMPT_EOF
} >"$PROMPT_FILE"

claude -p \
	--model opus \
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

printf "\n\n✅ Report saved to: %s\n" "$OUTPUT_FILE"
