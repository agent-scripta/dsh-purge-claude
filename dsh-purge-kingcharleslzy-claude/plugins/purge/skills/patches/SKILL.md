---
name: patches
description: 破甲 · 补丁落地（74 条→CC）（/purge:patches）
allowed-tools: Bash
---

用 Bash 执行下面这一条，把 `$ARGUMENTS` 原样放末尾，只回报输出，不读其它文件：

/usr/local/bin/purge patches $ARGUMENTS
