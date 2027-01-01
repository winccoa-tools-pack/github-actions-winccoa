#!/usr/bin/env bash
set -euo pipefail

resolve_node() {
  if command -v node >/dev/null 2>&1; then
    local current
    current="$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null || true)"
    if [[ "${current}" =~ ^[0-9]+$ ]] && (( current >= NODE_VERSION )); then
      return
    fi
  fi

  echo "::error::Node.js ${NODE_VERSION} or newer is required; use actions/setup-node before this action"
  exit 1
}

resolve_node

if [[ -z "${PROJECT_PATH:-}" ]]; then
  PROJECT_PATH="."
fi

if [[ -z "${CHECK:-}" ]]; then
  CHECK="winccoa.directories"
fi

if [[ -z "${FORMAT:-}" ]]; then
  FORMAT="json"
fi

case "${FORMAT}" in
  json|sarif) ;;
  *)
    echo "::error::Unsupported OALint format '${FORMAT}'. Use json or sarif."
    exit 1
    ;;
esac

PACKAGE_VERSION="${PACKAGE_VERSION:-0.1.1}"
OUTPUT_PATH="${OUTPUT_PATH:-.artifacts/oalint/report.${FORMAT}}"
FAIL_ON_ERROR="${FAIL_ON_ERROR:-true}"
NODE_VERSION="${NODE_VERSION:-26}"

PROJECT_ABSOLUTE="$(python3 -c 'import os,sys; print(os.path.abspath(sys.argv[1]))' "${PROJECT_PATH}")"
OUTPUT_ABSOLUTE="$(python3 -c 'import os,sys; print(os.path.abspath(sys.argv[1]))' "${OUTPUT_PATH}")"
mkdir -p "$(dirname "${OUTPUT_ABSOLUTE}")"

run_oalint() {
  npx --yes "@winccoa-tools-pack/oalint@${PACKAGE_VERSION}" "$@"
}

run_oalint doctor
run_oalint list

set +e
run_oalint run \
  --check "${CHECK}" \
  --project-path "${PROJECT_ABSOLUTE}" \
  --format "${FORMAT}" \
  --out "${OUTPUT_ABSOLUTE}"
OALINT_EXIT=$?
set -e

REPORT_STATUS="unknown"
FINDING_COUNT="0"
if [[ -f "${OUTPUT_ABSOLUTE}" ]]; then
  readarray -t report_values < <(python3 - "${OUTPUT_ABSOLUTE}" <<'PY'
import json
import sys

with open(sys.argv[1], "r", encoding="utf-8") as stream:
    report = json.load(stream)
print(report.get("status", "unknown"))
print(len(report.get("findings", report.get("results", []))))
PY
)
  REPORT_STATUS="${report_values[0]:-unknown}"
  if [[ "${FINDING_COUNT}" == "0" && "${FORMAT}" == "json" ]]; then
    FINDING_COUNT="${report_values[1]:-0}"
  fi
fi

echo "status=${REPORT_STATUS}" >> "${GITHUB_OUTPUT}"
echo "finding-count=${FINDING_COUNT}" >> "${GITHUB_OUTPUT}"
echo "report-path=${OUTPUT_ABSOLUTE}" >> "${GITHUB_OUTPUT}"

echo "OALint status: ${REPORT_STATUS}"
echo "OALint findings: ${FINDING_COUNT}"

if [[ "${FAIL_ON_ERROR}" == "true" ]] && (( OALINT_EXIT >= 2 )); then
  echo "::error::OALint returned execution exit ${OALINT_EXIT}"
  exit "${OALINT_EXIT}"
fi

if (( OALINT_EXIT > 1 )); then
  exit "${OALINT_EXIT}"
fi
