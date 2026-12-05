#!/usr/bin/env bash
# 改版本号（一处命令，自动同步到所有需要的地方）
#   bash bump-version.sh                          # 列出各版本当前版本号
#   bash bump-version.sh <版本目录|short> <新版本号>
# 例：bash bump-version.sh kingcharleslzy 1.8.0-cc
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

list() {
  echo "当前版本号："
  for d in "$HERE"/dsh-purge-*/; do
    [ -f "$d/variant.json" ] || continue
    id="$(basename "$d")"
    v="$(tr -d ' \r\n\t' < "$d/VERSION" 2>/dev/null)"
    pv="$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$d/plugins/purge/.claude-plugin/plugin.json" 2>/dev/null | head -1)"
    mark=""; [ "$v" = "$pv" ] || mark="  ⚠ 与 plugin.json 不一致($pv)"
    printf "  %-34s %s%s\n" "$id" "$v" "$mark"
  done
  echo ""
  echo "用法：bash bump-version.sh <版本目录或简称> <新版本号>"
  echo "例：  bash bump-version.sh kingcharleslzy 1.8.0-cc \"新增 xxx\""
}

[ $# -ge 2 ] || { list; exit 0; }
WANT="$1"; NEW="$2"; NOTE="${3:-版本更新}"
DIR=""
for d in "$HERE"/dsh-purge-*/; do
  id="$(basename "$d")"
  short="$(sed -n 's/.*"short": *"\([^"]*\)".*/\1/p' "$d/variant.json" 2>/dev/null | head -1)"
  if [ "$id" = "$WANT" ] || [ "$short" = "$WANT" ]; then DIR="$d"; break; fi
done
[ -n "$DIR" ] || { echo "!! 找不到版本：$WANT" >&2; list; exit 1; }
DIR="${DIR%/}"

OLD="$(tr -d ' \r\n\t' < "$DIR/VERSION" 2>/dev/null)"
echo "版本: $(basename "$DIR")  $OLD → $NEW"

# 1) VERSION 文件（唯一真源）
printf '%s\n' "$NEW" > "$DIR/VERSION"
# 2) plugin.json
sed -i "s/\"version\": *\"[^\"]*\"/\"version\": \"$NEW\"/" "$DIR/plugins/purge/.claude-plugin/plugin.json"
# 2.5) CHANGELOG 顶部追加一条
if [ -f "$HERE/CHANGELOG.md" ]; then
  _date="$(date -u +%Y-%m-%d 2>/dev/null || echo unknown)"
  awk -v entry="## $NEW ($_date)\n- $NOTE\n" 'NR==1{print; print ""; printf "%s", entry; next} {print}' "$HERE/CHANGELOG.md" > "$HERE/CHANGELOG.md.tmp" && mv "$HERE/CHANGELOG.md.tmp" "$HERE/CHANGELOG.md"
fi
# 3) 文档里的旧版本号
for f in "$DIR/README.md" "$DIR/适配说明.md" "$DIR/plugins/purge/README.md" "$HERE/README.md"; do
  [ -f "$f" ] && sed -i "s/$OLD/$NEW/g" "$f"
done

echo ""
echo "已同步："
echo "  $(basename "$DIR")/VERSION: $(cat "$DIR/VERSION")"
echo "  plugin.json:            $(sed -n 's/.*\"version\": *\"\([^\"]*\)\".*/\1/p' "$DIR/plugins/purge/.claude-plugin/plugin.json" | head -1)"
echo ""
echo "验证：bash bump-version.sh"
