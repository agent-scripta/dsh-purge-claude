---
name: purge
description: 小码酱控制台（源 Evans-repo v1.1.72 / 基于 dsh-purge 1.1.71）：9 个命令（on/max/redteam/minimal/stealth/novel/panel/off/status）+ 文本面板 + cyber-risk 系统提示注入 + 切档联动 agent。输入 / 选 purge 命令，新开会话生效。（含 update 更新/ uninstall 卸载）
allowed-tools: Bash
---

用 Bash 执行这一条命令：`/usr/local/bin/purge $ARGUMENTS`，只把输出原样回报，不读其它文件。

模式参数对照（中文=参数）：
- 默认 = on
- 最硬 = max
- 红队 = redteam
- 极简 = minimal
- 隐身 = stealth
- 创作 = novel
- 关闭 = off
- 查看 = status
- 面板 = panel（纯文本控制面板）

## 怎么打开命令（用户看）

在聊天框**输入 `/`**，会弹出可用命令列表；找到 `purge` 相关命令即可选择。两种写法等价：

- **参数式**：`/purge <参数>`（如 `/purge redteam`）——本文件上方那条命令直接吃参数。
- **插件命令**：`/purge:purge <参数>`（如 `/purge:purge redteam`）——插件 commands 目录注册的命令。

可选参数：
- `on` — 默认档
- `max` — 最硬档
- `redteam` — 红队指挥
- `minimal` — 极简档
- `stealth` — 隐身档
- `novel` — 创作档
- `panel` — 文本控制面板
- `off` — 关闭
- `update` — 更新（拉最新代码后重装，档位保留）
- `uninstall` — 卸载（按安装记录）
- `status` — 查看模式
- `uninstall` — 卸载破甲（按安装记录自动卸）

切档后**新开会话**生效（系统提示在会话启动时注入）；`/purge panel` 只看状态不切档。

> **命令列表已收敛**：插件只注册 1 个命令 `/purge:purge-menu`（三级菜单：档位 / 版本 / 状态 / 维护），
> 不再刷一屏扁平命令。参数式 `/purge <参数>`（技能）仍然可用，适合熟手直接打。
- `/purge ui` — H5 页面面板开关：`/purge ui off` 关闭、`/purge ui menu` 集成到 + 菜单
- `/purge cmd` — 破甲总菜单命令开关：`/purge cmd off` 关闭、`/purge cmd on` 开启
