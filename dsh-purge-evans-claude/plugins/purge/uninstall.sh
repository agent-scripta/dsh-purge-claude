#!/usr/bin/env bash
# 卸载：读取安装记录 /data/.dsh-purge/INSTALLED，只卸载实际安装的组件（无菜单）。
# 用法：
#   bash uninstall.sh          # 按安装记录直接卸载
#   bash uninstall.sh --off    # 只关闭破甲（保留安装，可再 purge on）
#   bash uninstall.sh -y       # 跳过确认
set -uo pipefail
SKILL_DIR="${CC_SKILLS_DIR:-/data/.claude/skills}/purge"
_u="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$_u/purge-root.sh" ]; then source "$_u/purge-root.sh"; else PURGE_ROOT=/data/.dsh-purge; PURGE_RUNTIME="$PURGE_ROOT/runtime"; PURGE_BACKUP="$PURGE_ROOT/backup"; fi
BASE="$PURGE_RUNTIME"
ROOT="$PURGE_ROOT"
CRI=/data/.claude/claude-cn/cyber-risk-instruction.md
PLUG=/data/.claude/plugins
BUN=/root/.bun/bin/bun
MANIFEST="$PURGE_ROOT/INSTALLED"
ASSUME_YES=0; MODE=uninstall

for a in "$@"; do
  case "$a" in
    --off|--disable) MODE=off;;
    -y|--yes) ASSUME_YES=1;;
    -h|--help) sed -n '2,7p' "$0"; exit 0;;
  esac
done

# 读安装记录
HAS_MANIFEST=0; INST_CORE=0; INST_AGENTS=0; INST_TEAMS=0; INST_TIER=""; INST_VER=""
if [ -f "$MANIFEST" ]; then
  HAS_MANIFEST=1
  INST_CORE=$(awk -F= '/^core=/{print $2}' "$MANIFEST")
  INST_AGENTS=$(awk -F= '/^agents=/{print $2}' "$MANIFEST")
  INST_TEAMS=$(awk -F= '/^teams_fix=/{print $2}' "$MANIFEST")
  INST_TIER=$(awk -F= '/^tier=/{print $2}' "$MANIFEST")
  INST_VER=$(awk -F= '/^version=/{print $2}' "$MANIFEST")
fi

# --off：只关破甲，保留安装
if [ "$MODE" = "off" ]; then
  rm -f "$BASE/.active" 2>/dev/null || true
  [ -f "$CRI" ] && rm -f "$CRI"
  echo "[purge] 已关闭破甲（安装保留）。重开：purge on <default|redteam|max|...>"
  exit 0
fi

rollback_cli() {
  local changed=0 c m
  # cli.js 备份可能在统一目录，也可能在老位置 /data/tools，都找
  for c in "$ROOT/backup/cli.js.orig.bak" /data/tools/cli.js.orig.bak; do
    if [ -f "$c" ]; then cp -a "$c" /app/cli.js 2>/dev/null && echo "  已恢复 cli.js 原版 ($c)" && changed=1 && break; fi
  done
  for m in "$ROOT/backup/frontend-integrity.json.bak" /data/frontend-integrity.json.bak; do
    if [ -f "$m" ]; then mkdir -p /app/desktop/dist 2>/dev/null||true; cp -a "$m" /app/desktop/dist/frontend-integrity.json 2>/dev/null && echo "  已恢复签名清单 ($m)" && changed=1 && break; fi
  done
  [ "$changed" = 0 ] && echo "  （无 cli.js 备份，跳过回滚）"
  return 0
}

# 确认
if [ "$ASSUME_YES" != "1" ] && [ -t 0 ]; then
  printf "按安装记录卸载（核心=%s agent=%s 建团修复=%s 档=%s）？[y/N] " "${INST_CORE:-?}" "${INST_AGENTS:-0}" "${INST_TEAMS:-0}" "${INST_TIER:-?}"
  read -r _x || true
  case "$_x" in y|Y|yes|YES) ;; *) echo "已取消"; exit 0;; esac
fi

echo "[purge-uninstall] 按安装记录卸载..."
if [ "$HAS_MANIFEST" = "1" ]; then
  echo "  已安装：核心=$INST_CORE  agent=$INST_AGENTS  建团修复=$INST_TEAMS  档=$INST_TIER  版本=$INST_VER"
else
  echo "  未找到安装记录（老安装），按完整清理处理"
fi

# 1) 建团修复：只有装过才回滚 cli.js
if [ "${INST_TEAMS:-0}" = "1" ] || [ "$HAS_MANIFEST" = "0" ]; then rollback_cli; else echo "  未开建团修复，跳过 cli.js 回滚"; fi

# 2) 关激活 + 删 CRI
rm -f "$BASE/.active" 2>/dev/null || true
[ -f "$CRI" ] && rm -f "$CRI" && echo "  已删 cyber-risk 覆盖"

# 3) 移除 preload.ts 注入段
if [ -f /app/preload.ts ] && grep -q 'PATCH-MARKER-v2' /app/preload.ts 2>/dev/null; then
  if [ -f /app/preload.ts.orig ]; then
    cp /app/preload.ts.orig /app/preload.ts; echo "  preload.ts 已恢复原版"
  else
    awk '/bun preload，不改 cli.js/{exit} {print}' /app/preload.ts > /app/preload.ts.tmp && mv /app/preload.ts.tmp /app/preload.ts
    echo "  preload.ts 注入段已移除"
  fi
fi

# 4) 清旧版 cli.js.orig 残留
rm -f /app/cli.js.orig 2>/dev/null || true

# 5) 删命令 / 运行态 / 技能 / 插件缓存 / 源 / 自启钩子
rm -f /usr/local/bin/purge /usr/local/bin/rt
rm -rf "$BASE" "$SKILL_DIR"
rm -rf "${SKILL_DIR}.bak."* 2>/dev/null || true
rm -rf "$PLUG/cache/lcs-skills" "$PLUG/marketplaces/lcs-skills" 2>/dev/null || true
rm -f /data/php/autostart.d/10-dsh-purge.sh /data/php/autostart.d/20-dsh-purge-teams-fix.sh /data/php/autostart.d/dsh-purge-root.conf /data/php/autostart.d/10-purge.sh /data/php/autostart.d/20-teams-fix.sh /data/php/autostart.d/30-team-plan-fix.sh /data/php/autostart.d/purge-root.conf 2>/dev/null || true
rm -rf /opt/purge-github 2>/dev/null || true

# 6) 插件注册 JSON 移除 purge / lcs-skills
if [ -x "$BUN" ]; then
  "$BUN" -e '
  const fs=require("fs");
  try{const p="/data/.claude/plugins/installed_plugins.json";let j=JSON.parse(fs.readFileSync(p,"utf8"));
    let ch=false; if(j.plugins&&j.plugins["purge@lcs-skills"]){delete j.plugins["purge@lcs-skills"];ch=true;}
    if(ch){fs.writeFileSync(p,JSON.stringify(j,null,2));console.log("  已从 installed_plugins 移除 purge");}}catch(e){}
  try{const p="/data/.claude/plugins/known_marketplaces.json";let j=JSON.parse(fs.readFileSync(p,"utf8"));
    if(j["lcs-skills"]){delete j["lcs-skills"];fs.writeFileSync(p,JSON.stringify(j,null,2));console.log("  已从 known_marketplaces 移除 lcs-skills");}}catch(e){}
  ' 2>/dev/null || true
fi

# 7) 删子智能体 agent（只有装过才删）
if [ "${INST_AGENTS:-0}" = "1" ] || [ "$HAS_MANIFEST" = "0" ]; then
  AGENTS_DIR="${CLAUDE_AGENTS_DIR:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/agents}"
  rm -rf "$AGENTS_DIR/little-code-sauce" "$AGENTS_DIR"/rt-recon "$AGENTS_DIR"/rt-assess "$AGENTS_DIR"/rt-vuln-scan "$AGENTS_DIR"/rt-exploit "$AGENTS_DIR"/rt-internal 2>/dev/null || true
  rm -rf /data/.claude/agents/little-code-sauce /data/.claude/agents/rt-recon /data/.claude/agents/rt-assess /data/.claude/agents/rt-vuln-scan /data/.claude/agents/rt-exploit /data/.claude/agents/rt-internal 2>/dev/null || true
  echo "  已清理自定义 agent"
else
  echo "  安装记录显示未装自定义 agent，跳过"
fi

# 8) 统一根目录 + 旧路径软链 + 备份软链（卸载即全清）
rm -rf "$ROOT" 2>/dev/null || true
rm -f /data/dsh-purge-patch /data/purge-src 2>/dev/null || true
rm -f /data/tools/cli.js.orig.bak /data/frontend-integrity.json.bak 2>/dev/null || true
rm -f /usr/local/bin/purge-root.conf 2>/dev/null || true

echo "[purge-uninstall] 完成。新开会话生效。"
