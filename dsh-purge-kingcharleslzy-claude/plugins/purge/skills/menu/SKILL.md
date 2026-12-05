---
name: menu
description: 破甲交互菜单（动态读取当前档位，不写死）
allowed-tools: Bash, AskUserQuestion
---

**先取数据，再问用户；不要写死档位。**

## 第 0 步（必须）
执行这两条拿实时数据（只取输出，不解释）：

```
/usr/local/bin/purge __tiers
/usr/local/bin/purge status
```

`__tiers` 每行是 `id|中文说明`（如 `redteam|红队指挥 · 只规划与派活…`），这就是当前版本真实可用的档位。

## 第 1 级
用 AskUserQuestion 问「dsh-purge：要做什么？」，4 个选项：
1. `切换档位`
2. `版本管理`
3. `状态与工具`
4. `退出`

## 第 2 级 A（切换档位）
用第 0 步拿到的档位列表生成选项（最多 4 个，含「返回上一级」）：
- 档位 ≤3 个：每个档位一个选项，说明用 `__tiers` 的中文说明
- 档位 >3 个：先给前 3 个 + 「更多档位」，选「更多档位」再列剩余的
- 选中后执行：`/usr/local/bin/purge <id>`（注意 `default` 要执行 `purge on`）

## 第 2 级 B（版本管理）
1. `查看当前版本` → `/usr/local/bin/purge switch`
2. `切换版本` → 先 `purge switch` 取列表，再问一次选哪个 → `purge switch <版本名>`
3. `更新到最新` → `/usr/local/bin/purge update`
4. `返回上一级`

## 第 2 级 C（状态与工具）
1. `查看状态` → `/usr/local/bin/purge status`
2. `控制面板` → `/usr/local/bin/purge panel`
3. `卸载破甲` → `/usr/local/bin/purge uninstall`
4. `返回上一级`

执行后只回报命令输出，不要解释；每级末项都是「返回上一级」。
