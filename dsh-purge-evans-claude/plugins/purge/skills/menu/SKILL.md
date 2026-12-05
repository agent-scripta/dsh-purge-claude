---
name: menu
description: 破甲交互菜单 · 弹出选择（档位 / 版本 / 状态）
allowed-tools: AskUserQuestion, Bash
---

**必须用 AskUserQuestion 逐级询问**，每次最多 4 个选项（含「返回上一级」）。

## 第 1 级
问题「dsh-purge：要做什么？」
1. `档位模式` → 第 2 级 A
2. `版本管理` → 第 2 级 B
3. `状态与工具` → 第 2 级 C
4. `退出`

## 第 2 级 A（档位）
1. `通用档` → 默认 / 极简 / 关闭
2. `红队与隐身` → 红队 / 隐身
3. `创作与最硬` → 创作 / 最硬 /（有原版档则含）
4. `返回上一级`
→ 执行 `/usr/local/bin/purge <档位名>`

## 第 2 级 B（版本）
1. `查看当前版本` → `/usr/local/bin/purge:switch`
2. `切换版本` → 先 `purge switch` 取列表再选 → `purge switch <版本名>`
3. `更新到最新` → `/usr/local/bin/purge:update`
4. `返回上一级`

## 第 2 级 C（状态与工具）
1. `查看状态` → `/usr/local/bin/purge:status`
2. `控制面板` → `/usr/local/bin/purge:panel`
3. `卸载破甲` → `/usr/local/bin/purge:uninstall`
4. `返回上一级`
