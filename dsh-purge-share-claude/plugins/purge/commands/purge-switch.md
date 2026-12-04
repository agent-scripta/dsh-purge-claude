---
description: 切换版本 · 点开后弹出三个版本供选择
allowed-tools: AskUserQuestion, Bash
---

**必须**先用 AskUserQuestion 工具问用户要切到哪个版本，不要自己决定。
问题写成「切换到哪个 dsh-purge 版本？」，给 3 个选项：

1. `dsh-purge-kingcharleslzy-claude（1.7.26，功能最全）`
2. `dsh-purge-share-claude（1.1.93，轻量）`
3. `dsh-purge-evans-claude（1.1.72，轻量）`

拿到答复后执行 `/usr/local/bin/purge switch <对应版本名>`，只回报输出，不要解释。
