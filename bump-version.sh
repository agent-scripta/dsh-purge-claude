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
    v="$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$d/variant.json" | head -1)"
    pv="$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$d/plugins/purge/.claude-plugin/plugin.json" 2>/dev/null | head -1)"
    mark=""; [ "$v" = "$pv" ] || mark="  ⚠ 与 plugin.json 不一致($pv)"
    printf "  %-34s %s%s\n" "$id" "$v" "$mark"
  done
  echo ""
  echo "用法：bash bump-version.sh <版本目录或简称> <新版本号>"
  echo "例：  bash bump-version.sh kingcharleslzy 1.8.0-cc"
}

[ $# -ge 2 ] || { list; exit 0; }
WANT="$1"; NEW="$2"
DIR=""
for d in "$HERE"/dsh-purge-*/; do
  id="$(basename "$d")"
  short="$(sed -n 's/.*"short": *"\([^"]*\)".*/\1/p' "$d/variant.json" 2>/dev/null | head -1)"
  if [ "$id" = "$WANT" ] || [ "$short" = "$WANT" ]; then DIR="$d"; break; fi
done
[ -n "$DIR" ] || { echo "!! 找不到版本：$WANT" >&2; list; exit 1; }
DIR="${DIR%/}"

OLD="$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$DIR/variant.json" | head -1)"
echo "版本: $(basename "$DIR")  $OLD → $NEW"

# 1) variant.json
sed -i "s/\"version\": *\"[^\"]*\"/\"version\": \"$NEW\"/" "$DIR/variant.json"
# 2) plugin.json
sed -i "s/\"version\": *\"[^\"]*\"/\"version\": \"$NEW\"/" "$DIR/plugins/purge/.claude-plugin/plugin.json"
# 3) 文档里的旧版本号
for f in "$DIR/README.md" "$DIR/适配说明.md" "$DIR/plugins/purge/README.md" "$HERE/README.md"; do
  [ -f "$f" ] && sed -i "s/$OLD/$NEW/g" "$f"
done

echo ""
echo "已同步："
grep -H '"version"' "$DIR/variant.json" "$DIR/plugins/purge/.claude-plugin/plugin.json" | sed "s#$HERE/##"
echo ""
echo "验证：bash bump-version.sh"
