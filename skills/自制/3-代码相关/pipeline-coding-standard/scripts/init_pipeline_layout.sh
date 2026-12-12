#!/usr/bin/env bash
set -euo pipefail

# ============================================================
#* 使用模板来初始化 pipeline 项目目录结构
#* 用法: bash init_pipeline_layout.sh <目标目录>
# ============================================================

die() { echo "[ERROR] $*" >&2; exit 1; }

# 1. Resolve paths
# ------------------------------------------------------------
[[ $# -eq 1 && -n "$1" ]] || die "用法: bash init_pipeline_layout.sh <目标目录>"

TEMPLATE_DIR=$(cd -- "$(dirname "${BASH_SOURCE[0]}")/../assets/project-template" && pwd -P)
mkdir -p -- "$1"
TARGET_DIR=$(cd -- "$1" && pwd -P)

# 2. Validate target
# ------------------------------------------------------------
[[ "$TARGET_DIR/" != "$TEMPLATE_DIR/"* ]] || die "Target is inside the template: $TARGET_DIR"
[[ -z "$(ls -A -- "$TARGET_DIR")" ]]      || die "Target is not empty: $TARGET_DIR"

# 3. Copy template and initialize Git
# ------------------------------------------------------------
cp -R -- "$TEMPLATE_DIR"/. "$TARGET_DIR"/
mkdir -p -- "$TARGET_DIR"/{meta,data,R,src,log}
git -C "$TARGET_DIR" rev-parse --is-inside-work-tree &>/dev/null || git -C "$TARGET_DIR" init -q

echo "[OK] Project initialized: $TARGET_DIR"
echo "[NOTE] Review and commit the baseline."
