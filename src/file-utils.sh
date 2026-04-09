#!/usr/bin/env bash

# Creates a local temporary directory based on the Git repository's root
# and a base name.
#
# Usage:
#   ```bash
#   make_local_tmp_dir "claude-code-review"
#   ```
#
# Returns: the path to the temporary directory
#
# Arguments:
# $1: the base name of the tmp directory
#
# Example:
#   ```bash
#   make_local_tmp_dir "claude-code-review"
#   ```
#
# Returns:
#   ```
#   /path/to/repository/tmp/claude-code-review-2025-05-22_143025
#   ```
#
make_local_tmp_dir() {
	local tmp_dir

	if [ -z "${PROJECT_ROOT:-}" ]; then
		PROJECT_ROOT=$(git rev-parse --show-toplevel)
	fi

	tmp_dir="${PROJECT_ROOT}/tmp/$1-$(date +%Y-%m-%d_%H%M%S)"
	mkdir -p "$tmp_dir"

	echo "$tmp_dir"
}

# Creates an output file inside a local temporary directory.
#
# It first creates a temporary directory under `${PROJECT_ROOT}/tmp` by
# delegating to `make_local_tmp_dir`, then creates the requested output file
# inside that directory.
#
# Arguments:
# $1: the temporary directory base name
# $2: the output file name
#
# Returns:
#   the full path to the created output file
#
# Example:
#   ```bash
#   make_local_tmp_output_file "claude-code-review" "claude-output.md"
#   ```
#
# Returns:
#   ```bash
#   /path/to/repository/tmp/claude-code-review-2025-05-22_143025/claude-output.md
#   ```
#
make_local_tmp_output_file() {
	# Multiple line because in bash, local var=$(cmd) returns 0 regardless of
	# cmd's exit status
	local tmp_dir
	tmp_dir=$(make_local_tmp_dir "$1")
	local output_file="${tmp_dir}/$2"

	touch "$output_file"
	echo "$output_file"
}
