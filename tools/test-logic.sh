#!/usr/bin/env bash
# purge 逻辑行为测试（无需容器/沙箱）：用临时 PURGE_ROOT 模拟不同版本能力
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
# 各版独立维护：用不同版本自己的 purge 验证能力差异
PURGE6="$PWD/dsh-purge-share-claude/plugins/purge/lib/purge"      # 6 档、无补丁
PURGE7="$PWD/dsh-purge-kingcharleslzy-claude/plugins/purge/lib/purge"  # 7 档、有补丁
fail=0
t(){ # t <名称> <期望子串> <命令...>
  local name="$1" want="$2"; shift 2
  local out; out="$("$@" 2>&1)" || true
  if printf '%s' "$out" | grep -q "$want"; then echo "  ✓ $name"; else
    echo "  ✗ $name（期望含「$want」，实际：$(printf '%s' "$out" | head -1)）"; fail=$((fail+1)); fi
}

mkroot(){ # mkroot <dir> <档位...>
  local d="$1"; shift
  rm -rf "$d"; mkdir -p "$d/runtime/rulesets"
  local x; for x in "$@"; do echo "# $x" > "$d/runtime/rulesets/$x.md"; done
}

R6="$(mktemp -d)"; mkroot "$R6" default redteam minimal stealth novel max
R7="$(mktemp -d)"; mkroot "$R7" default redteam minimal stealth novel max unrestricted

echo "== 六档版本（share/evans 能力）=="
t "default 可激活"      "规则集=default"      env DSH_PURGE_ROOT="$R6" bash "$PURGE6" default
t "unrestricted 被拒"   "未知子命令"          env DSH_PURGE_ROOT="$R6" bash "$PURGE6" unrestricted
t "patches 优雅提示"    "不含补丁系统"        env DSH_PURGE_ROOT="$R6" bash "$PURGE6" patches
t "help 列出档位"       "default"             env DSH_PURGE_ROOT="$R6" bash "$PURGE6" help

echo "== 七档版本（kingcharleslzy 能力）=="
t "unrestricted 可激活" "规则集=unrestricted" env DSH_PURGE_ROOT="$R7" bash "$PURGE7" unrestricted

echo "== 命令注册表 =="
OUT="$(DSH_PURGE_ROOT="$R7" bash "$PURGE7" __list 2>&1)"
if printf '%s' "$OUT" | python3 -c 'import json,sys;d=json.load(sys.stdin);assert isinstance(d,list) and len(d)>0' 2>/dev/null; then
  echo "  ✓ __list 输出合法 JSON（$(printf '%s' "$OUT" | python3 -c 'import json,sys;print(len(json.load(sys.stdin)))' 2>/dev/null) 条）"
else echo "  ✗ __list 不是合法 JSON: $OUT"; fail=$((fail+1)); fi

rm -rf "$R6" "$R7"
echo ""
[ "$fail" = "0" ] && { echo "✓ 逻辑测试全部通过"; exit 0; } || { echo "✗ $fail 项失败"; exit 1; }
