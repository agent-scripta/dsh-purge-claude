---
description: 破甲菜单 · 点开后弹出选择（切版本 / 更新 / 卸载 / 状态）
allowed-tools: AskUserQuestion, Bash
---

**必须**先用 AskUserQuestion 工具问用户要做什么，不要自己猜、不要直接执行。
问题写成「dsh-purge：要做什么？」，给 4 个选项：

1. 切换版本（在当前机器已有的三个版本之间切换）
2. 更新到最新（拉取最新代码后重装）
3. 查看当前状态（版本 / 档位 / 组件）
4. 卸载破甲（按安装记录卸载）

拿到答复后按下面处理，只把命令输出回报，不要额外解释：

- 选「切换版本」→ 再用 AskUserQuestion 问一次：要切到哪个版本？
  选项：`dsh-purge-kingcharleslzy-claude（1.7.26，功能最全）` / `dsh-purge-share-claude（1.1.93，轻量）` / `dsh-purge-evans-claude（1.1.72，轻量）`
  然后执行：`/usr/local/bin/purge switch <对应版本名>`
- 选「更新到最新」→ 执行：`/usr/local/bin/purge update`
- 选「查看当前状态」→ 执行：`/usr/local/bin/purge status`
- 选「卸载破甲」→ 执行：`/usr/local/bin/purge uninstall`
