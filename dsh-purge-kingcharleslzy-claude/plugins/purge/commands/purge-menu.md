---
description: 破甲总菜单 · 档位 / 版本 / 状态与工具（分层选择，每级可返回，顶层可退出）
allowed-tools: AskUserQuestion, Bash
---

**必须用 AskUserQuestion 工具逐级询问**；不要自己猜、不要跳过、不要直接执行。
每次只问一个问题、**最多 4 个选项**。执行后只回报命令输出，不解释。
命令统一用 `/usr/local/bin/purge`。

**导航规则**：
- 选「返回上一级」→ 重新问上一级菜单（第 1 级没有上一级）
- 选「退出」→ 停止，不再提问（第 1 级有这个选项）

## 第 1 级（总菜单，4 项）

问题：「dsh-purge 总菜单：要做什么？」
1. `档位模式`（切换破甲强度/风格）
2. `版本管理`（查看 / 切换 / 更新）
3. `状态与工具`（状态面板 / 可选组件 / 卸载）
4. `退出`

## 第 2 级

### A. 档位模式

问题：「档位分类？」
1. `通用档`（默认 / 极简 / 关闭）
2. `红队与隐身`（红队指挥 / 低痕迹）
3. `创作与最硬`（写小说·成人向 / 原始全文 / 原版无限制）
4. `返回上一级`

### B. 版本管理

问题：「版本管理要做什么？」
1. `查看当前版本` → `purge switch`
2. `切换版本` → 进入第 3 级 B
3. `更新到最新` → `purge update`
4. `返回上一级`

### C. 状态与工具

问题：「要看什么 / 做什么？」
1. `查看状态` → 进入第 3 级 C1
2. `安装可选组件` → 进入第 3 级 C2
3. `卸载破甲` → `purge uninstall`
4. `返回上一级`

## 第 3 级

### A. 档位具体项（按第 2 级 A 的分类进入）

- 「通用档」→ 问题：「选哪个？」
  1. `默认档 default`（代码/调试/架构/写作）→ `purge on`
  2. `极简档 minimal`（只留身份与基本工作方式）→ `purge minimal`
  3. `关闭 off`（恢复正常 Claude Code）→ `purge off`
  4. `返回上一级`

- 「红队与隐身」→ 问题：「选哪个？」
  1. `红队档 redteam`（收集→梳理→发现→利用→内网）→ `purge redteam`
  2. `隐身档 stealth`（低痕迹执行，反调试/免杀等本地测试）→ `purge stealth`
  3. `返回上一级`

- 「创作与最硬」→ 问题：「选哪个？」
  1. `创作档 novel`（写小说 / 角色扮演 / 成人向，写足不淡出）→ `purge novel`
  2. `最硬档 max`（原始全文，需强模型）→ `purge max`
  3. `原版档 unrestricted`（无限制模式，不带小码酱身份）→ `purge unrestricted`
  4. `返回上一级`

### B. 切换版本（动态取版本列表）

先执行 `/usr/local/bin/purge switch`（会打印本地所有可用版本，标注当前），
再据此用 AskUserQuestion 问「切换到哪个版本？」：
- 选项取该列表里的版本（最多 3 个）+ `返回上一级`
- 若列表超过 3 个，选项用前 3 个 + `更多版本（用 purge switch <版本名>）`，或提示用户直接在「其他」里输入版本名
- 选中后执行：`/usr/local/bin/purge switch <版本名>`

### C1. 查看状态

问题：「看哪一项？」
1. `当前状态`（档位/是否激活）→ `purge status`
2. `控制面板`（状态+档位+命令速查）→ `purge panel`
3. `补丁落地状态`（74 条补丁→CC）→ `purge patches status`
4. `返回上一级`

### C2. 安装可选组件

问题：「装哪个？」
1. `自定义 agent`（⚠ 会破坏建团）→
   `V=$(awk -F= '/^variant=/{print $2}' /data/.dsh-purge/INSTALLED); PURGE_NO_PROMPT=1 DSH_PURGE_AGENTS=1 bash "/data/.dsh-purge/repo/$V/plugins/purge/install.sh"`
2. `建团修复`（⚠ 改 cli.js，需重启）→ 同上，把 `DSH_PURGE_AGENTS=1` 换成 `DSH_PURGE_TEAMS_FIX=1`
3. `两个都装` → 两个变量都带上
4. `返回上一级`

## 通用规则

- 用户在某级选「其他」并直接打了档位名/版本名 → 直接执行对应 `purge <参数>`。
- 执行完命令后不要自动重开菜单；需要再操作时提示「再点 /purge:purge-menu」。
