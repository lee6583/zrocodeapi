#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
SRC_DIR="${REPO_ROOT}/backend/internal/web/dist"
DST_DIR="${SCRIPT_DIR}/frontend_dist"

if [[ ! -f "${SRC_DIR}/index.html" ]]; then
  echo "missing ${SRC_DIR}/index.html" >&2
  echo "run: cd ${REPO_ROOT}/frontend && pnpm build" >&2
  exit 1
fi

rm -rf "${DST_DIR}"
mkdir -p "${DST_DIR}"
cp -R "${SRC_DIR}/." "${DST_DIR}/"

echo "prepared frontend dist:"
echo "  source: ${SRC_DIR}"
echo "  target: ${DST_DIR}"
