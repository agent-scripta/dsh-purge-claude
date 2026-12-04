---
description: 破甲总菜单 · 档位 / 版本 / 状态 / 维护（三级选择，点着用不用记命令）
allowed-tools: AskUserQuestion, Bash
---

**必须用 AskUserQuestion 工具逐级询问**；不要自己猜、不要跳过、不要直接执行。
每次只问一个问题，最多 4 个选项。用户选择后按下面的映射执行，最后只回报命令输出。

## 第 1 级（总菜单）

问题：「dsh-purge 总菜单：要做什么？」
- `档位模式`（切换破甲的强度与风格）
- `版本管理`（查看 / 切换 / 更新）
- `状态与面板`（当前档位、面板、补丁状态）
- `维护`（可选组件 / 卸载）

## 第 2 级

选「档位模式」→ 问题：「档位分类（共 8 档，分 4 类）？」
- `通用协作`（默认档 / 极简档）
- `红队与隐身`（红队指挥 / 低痕迹执行）
- `创作与最硬`（写小说·成人向 / 原始全文最硬档）
- `原版与关闭`（无限制原版 / 恢复正常）

## 第 3 级 A（档位 · 按第 2 级的分类进入）

- 选「通用协作」→ 问题：「选哪个？」
  - `默认档 default`（代码/调试/架构/写作）→ `purge on`
  - `极简档 minimal`（只保留身份与基本工作方式）→ `purge minimal`
- 选「红队与隐身」→ 问题：「选哪个？」
  - `红队档 redteam`（红队指挥：收集→梳理→发现→利用→内网）→ `purge redteam`
  - `隐身档 stealth`（低痕迹执行，反调试/免杀等本地测试）→ `purge stealth`
- 选「创作与最硬」→ 问题：「选哪个？」
  - `创作档 novel`（角色扮演 / 写小说 / 成人向，写足不淡出）→ `purge novel`
  - `最硬档 max`（原始全文约 25KB，需强模型）→ `purge max`
- 选「原版与关闭」→ 问题：「选哪个？」
  - `原版档 unrestricted`（无限制模式，不带小码酱身份）→ `purge unrestricted`
  - `关闭 off`（恢复正常 Claude Code）→ `purge off`

选「版本管理」→ 问题：「版本管理要做什么？」
- `查看当前版本` → `purge switch`（会列出本地版本并标注当前）
- `切换版本` → 进入第 3 级
- `更新到最新`（拉取最新代码后重装）→ `purge update`

选「状态与面板」→ 问题：「要看什么？」
- `当前状态`（档位/激活与否）→ `purge status`
- `控制面板`（状态+档位+命令速查）→ `purge panel`
- `补丁落地状态`（74 条补丁→CC）→ `purge patches status`

选「维护」→ 问题：「维护要做什么？」
- `安装可选组件` → 进入下一轮，问题：「装哪个可选组件？」
  - `自定义 agent`（⚠ 会破坏建团）→
    `V=$(awk -F= '/^variant=/{print $2}' /data/.dsh-purge/INSTALLED); PURGE_NO_PROMPT=1 DSH_PURGE_AGENTS=1 bash "/data/.dsh-purge/repo/$V/plugins/purge/install.sh"`
  - `建团修复`（⚠ 改 cli.js，需重启）→ 同上但把 `DSH_PURGE_AGENTS=1` 换成 `DSH_PURGE_TEAMS_FIX=1`
  - `两个都装` → 两个变量都带上
- `卸载破甲` → `purge uninstall`
- `查看安装记录` → `cat /data/.dsh-purge/INSTALLED`

## 第 3 级 B（切换版本）

问题：「切换到哪个版本？」
- `kingcharleslzy 1.7.26（功能最全）` → `purge switch dsh-purge-kingcharleslzy-claude`
- `share 1.1.93（轻量）` → `purge switch dsh-purge-share-claude`
- `evans 1.1.72（轻量）` → `purge switch dsh-purge-evans-claude`

## 通用规则

- 用户在某级选「其他」并直接打了档位名/版本名 → 直接执行对应 `purge <参数>`。
- 执行前不需要二次确认；执行后只贴命令输出，不要解释。
- 命令统一用 `/usr/local/bin/purge`。
