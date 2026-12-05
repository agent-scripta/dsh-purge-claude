---
name: menu
description: 破甲 · 交互菜单（动态读取档位与命令）（/purge:menu）
allowed-tools: Bash, AskUserQuestion
---

**先取数据，再问用户；绝不写死档位/命令。**

## 第 0 步（必须）
执行这三条，只取输出，不解释：

```
/usr/local/bin/purge __tiers
/usr/local/bin/purge __tools
/usr/local/bin/purge status
```

- `__tiers`：每行 `id|中文说明` = 当前真实可用档位
- `__tools`：每行 `id|中文名` = 当前可用的工具命令（**已被关闭的功能不会出现**，例如没装文本面板就没有 `panel`）

## 第 1 级
AskUserQuestion 问「dsh-purge：要做什么？」，4 个选项：
1. `切换档位`
2. `版本管理`
3. `状态与工具`
4. `退出`

## 第 2 级 A（切换档位，用 `__tiers` 动态生成）
- 档位 ≤3 个：每个一选项，说明用 `__tiers` 的中文
- 档位 >3 个：前 3 个 + 「更多档位」，选「更多」再列剩余
- 选中执行 `/usr/local/bin/purge <id>`（`default` 要执行 `purge on`）
- 末项「返回上一级」

## 第 2 级 B（版本管理）
1. `查看当前版本` → `purge switch`
2. `切换版本` → 先 `purge switch` 取列表再选 → `purge switch <版本>`
3. `更新到最新` → `purge update`
4. `返回上一级`

## 第 2 级 C（状态与工具，按 `__tools` 动态，只列存在的）
把第 0 步 `__tools` 里**实际存在**的条目列成选项（最多 3 个 + 返回）：
- 有 `status` → `查看状态`（purge status）
- 有 `panel` → `控制面板`（purge panel）
- 有 `uninstall` → `卸载破甲`（purge uninstall）
- **没有的绝对不出现**（如没装文本面板就不显示「控制面板」）
- 末项「返回上一级」

执行后只回报命令输出，不要解释。
