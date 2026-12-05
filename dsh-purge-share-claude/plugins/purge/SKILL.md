---
name: purge
description: 破甲控制台（/purge <子命令>）：档位切换、文本面板、补丁、红队技能、update/switch/ui/uninstall；不带参数或 /purge menu 打开交互菜单
allowed-tools: Bash, AskUserQuestion
---

**唯一控制入口：`/purge <子命令>`**（`/purge:purge-xxx` 不存在）。

> 注意：`/purge:<技能名>`（如 `/purge:active-scan`）是 23 个红队技能，正常可用；
> 它们不是控制命令，别和 `/purge <子命令>` 混。

## 情况 A：`$ARGUMENTS` 为空 或 等于 `menu`

用 **AskUserQuestion** 工具逐级询问（每次最多 4 个选项，含「返回上一级」），
按下面映射执行，最后只回报命令输出，不要解释。

### 第 1 级
问题「dsh-purge：要做什么？」
1. `档位模式` → 第 2 级 A
2. `版本管理` → 第 2 级 B
3. `状态与工具` → 第 2 级 C
4. `退出`

### 第 2 级 A（档位）
1. `通用档` → 默认 / 极简 / 关闭
2. `红队与隐身` → 红队 / 隐身
3. `创作与最硬` → 创作 novel / 最硬 max /（有 unrestricted 则含原版档）
4. `返回上一级`
→ 选中后执行 `/usr/local/bin/purge <档位名>`

### 第 2 级 B（版本）
1. `查看当前版本` → `/usr/local/bin/purge switch`
2. `切换版本` → 先跑 `purge switch` 取列表，再问一次选哪个 → `purge switch <版本名>`
3. `更新到最新` → `/usr/local/bin/purge update`
4. `返回上一级`

### 第 2 级 C（状态与工具）
1. `查看状态` → `/usr/local/bin/purge status`
2. `控制面板` → `/usr/local/bin/purge panel`
3. `卸载破甲` → `/usr/local/bin/purge uninstall`
4. `返回上一级`

## 情况 B：其它参数

用 Bash 执行这一条，把 `$ARGUMENTS` 原样放在末尾，只回报输出，不读其它文件：

```
/usr/local/bin/purge $ARGUMENTS
```

---

常用子命令（给用户看）：

- `/purge on` 默认档 ｜ `/purge redteam` 红队 ｜ `/purge max` 最硬 ｜ `/purge minimal` 极简
- `/purge stealth` 隐身 ｜ `/purge novel` 创作 ｜ `/purge unrestricted` 原版 ｜ `/purge off` 关闭
- `/purge panel` 文本面板 ｜ `/purge status` 查看状态 ｜ `/purge patches` 补丁
- `/purge switch` 列版本 ｜ `/purge switch <版本>` 切换 ｜ `/purge update` 更新
- `/purge ui off|menu` H5 面板开关 ｜ `/purge uninstall` 卸载
