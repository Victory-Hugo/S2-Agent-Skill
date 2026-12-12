#!/usr/bin/env bash

#* ============================================================
#* Step 1. 数据预处理主执行脚本
#* ============================================================

set -euo pipefail

#* 加载同名 conf
PROJECT_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
STEP=$(basename "${BASH_SOURCE[0]}" .sh)
source "$PROJECT_ROOT/script/load_config.sh" "$PROJECT_ROOT/conf/$STEP.toml"

PYTHON_BIN=$(require_tool "$CFG_TOOLS_PYTHON_BIN")
MODULE_1_1=$(resolve_path "$CFG_TOOLS_MODULE_1_1")
INPUT_TABLE=$(resolve_path "$CFG_PATHS_INPUT_TABLE")
CACHE_TABLE=$(resolve_path "$CFG_PATHS_CACHE_TABLE")
RESULT_TABLE=$(resolve_path "$CFG_PATHS_RESULT_TABLE")

mkdir -p "$(dirname "$CACHE_TABLE")" "$(dirname "$RESULT_TABLE")"

# 计算或复用缓存；先写 .part，成功后再替换
if [[ "$CFG_RUNTIME_OVERWRITE" == "true" || ! -s "$CACHE_TABLE" ]]; then
    "$PYTHON_BIN" "$MODULE_1_1" \
        --input  "$INPUT_TABLE" \
        --output "$CACHE_TABLE.part" \
        --jobs   "$CFG_RUNTIME_JOBS"
    mv "$CACHE_TABLE.part" "$CACHE_TABLE"
else
    echo "[CACHE] reuse $CACHE_TABLE"
fi

# 发布正式结果
cp "$CACHE_TABLE" "$RESULT_TABLE"
echo "[OK] $STEP finished."
