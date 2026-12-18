#!/bin/sh
# SPDX-FileCopyrightText: 2026 Vondor
# SPDX-License-Identifier: CC0-1.0
#
# Applies the team's standard repository settings and the `Protect main`
# ruleset (Agent-Teams general/rules/repo-settings.md) to one repository.
# Run it on the maintainer's computer with his own `gh` login; cloud agent
# sessions cannot write repository settings.
#
#   tools/apply-repo-settings.sh OWNER/REPO "Check name" ["Check name" ...]
#
# Each "Check name" is a CI job name that must pass before merging (the
# `name:` of a job in .github/workflows/ci.yml). Running it again updates the
# existing ruleset instead of adding a second one. Prints what it did.

set -eu

[ $# -ge 1 ] || { echo "usage: $0 OWNER/REPO [required check ...]" >&2; exit 2; }
repo=$1
shift

echo "Repository settings for $repo"
gh api -X PATCH "repos/$repo" \
    -F allow_merge_commit=false -F allow_squash_merge=true -F allow_rebase_merge=true \
    -F allow_auto_merge=true -F delete_branch_on_merge=true \
    -F has_issues=true -F has_projects=false -F has_wiki=false -F has_discussions=false \
    -f squash_merge_commit_title=COMMIT_OR_PR_TITLE -f squash_merge_commit_message=COMMIT_MESSAGES \
    --jq '"  merge commit \(.allow_merge_commit), squash \(.allow_squash_merge), rebase \(.allow_rebase_merge), auto-merge \(.allow_auto_merge), delete branches \(.delete_branch_on_merge)"'

# Secret scanning and push protection: free on public repositories; on a
# private one without GitHub Advanced Security this is refused, which is fine.
if gh api -X PATCH "repos/$repo" --input - >/dev/null 2>&1 <<'EOF'
{"security_and_analysis":{"secret_scanning":{"status":"enabled"},"secret_scanning_push_protection":{"status":"enabled"}}}
EOF
then echo "  secret scanning and push protection on"
else echo "  secret scanning not available for this repository (skipped)"
fi

checks=""
for c in "$@"; do
    checks="$checks${checks:+,}{\"context\":\"$c\",\"integration_id\":15368}"
done
status_rule=""
if [ -n "$checks" ]; then
    status_rule=',{"type": "required_status_checks", "parameters": {"strict_required_status_checks_policy": false, "do_not_enforce_on_create": false, "required_status_checks": ['"$checks"']}}'
fi

ruleset=$(cat <<EOF
{
  "name": "Protect main",
  "target": "branch",
  "enforcement": "active",
  "bypass_actors": [{"actor_id": 5, "actor_type": "RepositoryRole", "bypass_mode": "always"}],
  "conditions": {"ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []}},
  "rules": [
    {"type": "deletion"},
    {"type": "non_fast_forward"},
    {"type": "required_linear_history"},
    {"type": "pull_request", "parameters": {
      "required_approving_review_count": 0,
      "dismiss_stale_reviews_on_push": true,
      "require_code_owner_review": false,
      "require_last_push_approval": false,
      "required_review_thread_resolution": true,
      "allowed_merge_methods": ["squash", "rebase"]}}$status_rule
  ]
}
EOF
)

# Rulesets need a public repository (or GitHub Pro); a private one on the
# free plan answers 403 and gets no protection at all.
if ! err=$(gh api "repos/$repo/rulesets" 2>&1 >/dev/null); then
    echo "Ruleset NOT applied: $err" >&2
    echo "If $repo is private on a free plan, main stays unprotected until it is made public (maintainer's decision); then run this again." >&2
    exit 1
fi
id=$(gh api "repos/$repo/rulesets" --jq '.[] | select(.name == "Protect main") | .id' | head -n 1)
if [ -n "$id" ]; then
    echo "$ruleset" | gh api -X PUT "repos/$repo/rulesets/$id" --input - --jq '"Ruleset updated: id \(.id), \(._links.html.href)"'
else
    echo "$ruleset" | gh api -X POST "repos/$repo/rulesets" --input - --jq '"Ruleset created: id \(.id), \(._links.html.href)"'
fi
echo "Required checks: ${*:-none}"
