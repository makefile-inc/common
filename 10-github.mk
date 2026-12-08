# Copyright 2026
# license that can be found in the LICENSE file.

##@ Common. Github

check/installed/gh: export BIN_NAME = gh
check/installed/gh: ## Github CLI
	@$(MAKE) check/installed/bin

common/github/upgrade-with-pr: check/installed/gh ## Run target, commit and push changes to branch, and open/comment PR via gh-cli
	@##~ TARGET_NAME=NAME           - make target to run before checking git diff.
	@##~                              Required
	@##~ PR_BRANCH=BRANCH           - target git branch name for commit and PR.
	@##~                              Required
	@##~ PR_BASE_BRANCH=BRANCH      - base branch to create PR against and merge updates from.
	@##~                              Optional. By default, current branch or main
	@##~ PR_TITLE=TITLE             - pull request title (also used as commit message).
	@##~                              Required
	@##~ PR_BODY=BODY               - pull request description body
	@##~                              Optional
	@##~ PR_ASSIGNEES=USERS         - comma-separated GitHub usernames (without @) to assign PR and mention in comment.
	@##~                              Optional
	@##~ FILES_TO_CHECK=REGEXPS...  - passed to common/git/check/has-diff.
	@##~                              Optional
	@##~ FILES_TO_SKIP=REGEXPS...   - passed to common/git/check/has-diff.
	@##~                              Optional
	@##~ SKIP_NEW_FILES=true        - passed to common/git/check/has-diff.
	@##~                              Optional
	@${INCLUDE_ECHO} \
	${INCLUDE_SPLIT} \
	set -Eeuo pipefail; \
	target_name="$${TARGET_NAME:-}"; \
	pr_branch="$${PR_BRANCH:-}"; \
	pr_base_branch="$${PR_BASE_BRANCH:-}"; \
	pr_title="$${PR_TITLE:-}"; \
	pr_body="$${PR_BODY:-}"; \
	pr_assignees_raw="$${PR_ASSIGNEES:-}"; \
	if [ -z "$$target_name" ]; then \
		exit_with_err "TARGET_NAME is required"; \
	fi; \
	if [ -z "$$pr_branch" ]; then \
		exit_with_err "PR_BRANCH is required"; \
	fi; \
	if [ -z "$$pr_title" ]; then \
		exit_with_err "PR_TITLE is required"; \
	fi; \
	if [ -z "$$pr_base_branch" ]; then \
		pr_base_branch="$$(git branch --show-current || true)"; \
		if [ -z "$$pr_base_branch" ] || [[ "$$pr_base_branch" == "$$pr_branch" ]]; then \
			pr_base_branch="main"; \
		fi; \
	fi; \
	echo_info "Fetching origin..."; \
	if ! git fetch origin; then \
		exit_with_err "Cannot fetch origin"; \
	fi; \
	if ! git show-ref --verify --quiet "refs/remotes/origin/$${pr_base_branch}"; then \
		exit_with_err "Base branch 'origin/$${pr_base_branch}' not found"; \
	fi; \
	if git show-ref --verify --quiet "refs/remotes/origin/$${pr_branch}"; then \
		echo_info "Remote branch 'origin/$${pr_branch}' exists. Checking out and syncing with 'origin/$${pr_base_branch}'..."; \
		if ! git checkout -B "$$pr_branch" "origin/$${pr_branch}"; then \
			exit_with_err "Cannot checkout branch '$$pr_branch' from 'origin/$${pr_branch}'"; \
		fi; \
		if ! git merge --no-edit "origin/$${pr_base_branch}"; then \
			git merge --abort || true; \
			exit_with_err "Merge conflict while merging 'origin/$${pr_base_branch}' into '$$pr_branch'"; \
		fi; \
	else \
		echo_info "Remote branch 'origin/$${pr_branch}' not found. Creating branch '$$pr_branch' from 'origin/$${pr_base_branch}'..."; \
		if ! git checkout -B "$$pr_branch" "origin/$${pr_base_branch}"; then \
			exit_with_err "Cannot create branch '$$pr_branch' from 'origin/$${pr_base_branch}'"; \
		fi; \
	fi; \
	echo_info "Running target '$$target_name'..."; \
	if ! $(MAKE) "$$target_name"; then \
		exit_with_err "Target '$$target_name' failed"; \
	fi; \
	if $(MAKE) common/git/check/has-diff \
		TARGET_NAME="" \
		FILES_TO_CHECK="$${FILES_TO_CHECK:-}" \
		FILES_TO_SKIP="$${FILES_TO_SKIP:-}" \
		SKIP_NEW_FILES="$${SKIP_NEW_FILES:-}"; then \
		echo_info "No relevant changes detected. Nothing to commit or PR"; \
		exit 0; \
	fi; \
	echo_info "Changes detected. Committing and pushing to '$$pr_branch'..."; \
	if ! git add -A; then \
		exit_with_err "Cannot stage changes with git add"; \
	fi; \
	if ! git commit -m "$$pr_title"; then \
		exit_with_err "Cannot commit changes"; \
	fi; \
	if ! git push -u origin "$$pr_branch"; then \
		exit_with_err "Cannot push branch '$$pr_branch'"; \
	fi; \
	assignees_csv=""; \
	mentions_str=""; \
	if [ -n "$$pr_assignees_raw" ]; then \
		declare -a assignees_arr=(); \
		split_by_comma "assignees_arr" "$$pr_assignees_raw" "trim_spaces"; \
		for u in "$${assignees_arr[@]}"; do \
			u="$${u#@}"; \
			if [ -z "$$u" ]; then \
				continue; \
			fi; \
			if [ -z "$$assignees_csv" ]; then \
				assignees_csv="$$u"; \
			else \
				assignees_csv="$${assignees_csv},$${u}"; \
			fi; \
			if [ -z "$$mentions_str" ]; then \
				mentions_str="@$${u}"; \
			else \
				mentions_str="$${mentions_str} @$${u}"; \
			fi; \
		done; \
	fi; \
	existing_pr=""; \
	if ! existing_pr="$$(gh pr list --base "$$pr_base_branch" --head "$$pr_branch" --state open --json number --jq '.[0].number // empty')"; then \
		exit_with_err "Cannot query open pull requests via gh"; \
	fi; \
	if [ -z "$$existing_pr" ]; then \
		echo_info "Creating new pull request for branch '$$pr_branch' into '$$pr_base_branch'..."; \
		declare -a pr_create_args=( \
			"--base" \
			"$$pr_base_branch" \
			"--head" \
			"$$pr_branch" \
			"--title" \
			"$$pr_title" \
			"--body" \
			"$$pr_body" \
		); \
		if [ -n "$$assignees_csv" ]; then \
			pr_create_args+=("--assignee" "$$assignees_csv"); \
		fi; \
		if ! gh pr create "$${pr_create_args[@]}"; then \
			exit_with_err "Cannot create pull request"; \
		fi; \
	else \
		echo_info "Open pull request #$$existing_pr already exists. Adding comment..."; \
		comment_msg="Have upgrades"; \
		if [ -n "$$mentions_str" ]; then \
			comment_msg="$${mentions_str} Have upgrades"; \
		fi; \
		if ! gh pr comment "$$existing_pr" --body "$$comment_msg"; then \
			exit_with_err "Cannot comment on pull request #$$existing_pr"; \
		fi; \
	fi

.PHONY: check/installed/gh common/github/upgrade-with-pr
