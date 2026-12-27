#!/usr/bin/env bash
# vehicle-class: in-repo-pipeline
# sync-incremental.sh — diff-driven incremental Cognee sync (EF-091)
#
# Computes the *.md/*.ttl files added, modified and deleted between a base
# commit and HEAD, excludes the ontology anchor (it is never a corpus
# document) and raw backlog items (EF-057 — they live in the independent
# file-based backlog graph), and dispatches cognee-sync with the resulting
# --added/--modified/--deleted lists.
#
# Extracted from skills/update-spec-graph/SKILL.md (EF-091, Standard 15
# requirement 9): the incremental-vs-full *choice* stays judgment in the
# skill; this script is the known recipe for actually running the
# incremental path once that choice is made.
#
# Usage:
#   bash "${EPOSFORGE_HOME:?set EPOSFORGE_HOME}/.eposforge/spec-graph/cognee/scripts/sync-incremental.sh" <base-commit> [cognee-sync args...]
#
# <base-commit> = the last commit whose changes are already reflected in the
# KG (e.g. the commit recorded the last time this script, or the manual
# recipe it replaces, ran successfully). Extra arguments (e.g. --dry-run)
# are forwarded verbatim to cognee-sync.
set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "${REPO_ROOT}"

BASE="${1:?usage: sync-incremental.sh <base-commit> [cognee-sync args...]}"
shift
EXTRA_ARGS=("$@")

ONTOLOGY_TTL='00-vision/01-ontology.ttl'
EXCLUDE_PATHS_RE='(^|/)(backlog/|\.eposforge/backlog/|plans/)'

ADDED=$(git diff --name-only --diff-filter=A "${BASE}..HEAD" -- '*.md' '*.ttl' | grep -vxF "${ONTOLOGY_TTL}" | grep -vE "${EXCLUDE_PATHS_RE}" || true)
MODIFIED=$(git diff --name-only --diff-filter=M "${BASE}..HEAD" -- '*.md' '*.ttl' | grep -vxF "${ONTOLOGY_TTL}" | grep -vE "${EXCLUDE_PATHS_RE}" || true)
DELETED=$(git diff --name-only --diff-filter=D "${BASE}..HEAD" -- '*.md' '*.ttl' | grep -vxF "${ONTOLOGY_TTL}" | grep -vE "${EXCLUDE_PATHS_RE}" || true)

if [[ -z "${ADDED}" && -z "${MODIFIED}" && -z "${DELETED}" ]]; then
  echo "sync-incremental: no eligible *.md/*.ttl changes between ${BASE} and HEAD"
  exit 0
fi

# The state DB is keyed by absolute path, and cognee-sync reads the files itself:
# a relative name is not found, and if found would be stored as a second document.
absolute() { [[ -z "$1" ]] || sed "s|^|${REPO_ROOT}/|" <<<"$1"; }
ADDED="$(absolute "${ADDED}")"
MODIFIED="$(absolute "${MODIFIED}")"
DELETED="$(absolute "${DELETED}")"

# --project, not --directory: stay in the repository root, so a relative path in the
# forwarded arguments (--upload-ontology) resolves. The settings match bulk-rebuild.sh.
COGNEE_HTTP_TIMEOUT="${COGNEE_HTTP_TIMEOUT:-3600}" \
COGNEE_CHUNKS_PER_BATCH="${COGNEE_CHUNKS_PER_BATCH:-6}" \
AZURE_API_BASE=https://fp-llm-gateway.openai.azure.com/ \
AZURE_API_VERSION=2024-12-01-preview \
INFERENCE_PROVIDER=azure-foundry \
COGNEE_REQUIRE_AZURE_ROUTING=1 \
INFERENCE_BUDGET_REPO_KEY=eposforge \
COGNEE_TOKEN_USAGE_FILE=/mnt/raid-storage/docker-volume-mounts/cognee/data/token-usage.jsonl \
LLM_MODEL=azure/mdl-openai-gpt41mini-std-eus2-r1 \
EMBEDDING_MODEL=azure/mdl-openai-textembed3large-std-eus2-r1 \
epos-secrets uv run --project "${REPO_ROOT}/.eposforge/spec-graph/cognee/sync" cognee-sync --ontology-key "${COGNEE_ONTOLOGY_KEY:-eposforge}" \
    "${EXTRA_ARGS[@]}" \
    ${ADDED:+--added ${ADDED}} \
    ${MODIFIED:+--modified ${MODIFIED}} \
    ${DELETED:+--deleted ${DELETED}}

[[ " ${EXTRA_ARGS[*]} " != *" --dry-run "* ]] || exit 0

# As in bulk-rebuild.sh: without a checkpoint the new nodes are lost on an unclean stop.
if curl -sf -X POST "${COGNEE_API_URL:-http://127.0.0.1:18000}/api/v1/search" -H 'Content-Type: application/json' \
     -d '{"searchType":"CYPHER","query":"CHECKPOINT"}' >/dev/null; then
  echo "sync-incremental: checkpoint issued"
else
  echo "sync-incremental: WARNING — checkpoint call failed; the update may not survive an unclean stop" >&2
fi
