---
description: 破甲总命令 · /purge <子命令>（on/redteam/max/novel/update/switch/ui/cmd/status/panel/help…），新增功能只改 purge 脚本，不用加命令文件
allowed-tools: Bash
---

用 Bash 执行下面这一条，把 `$ARGUMENTS` 原样放在末尾；只把输出原样回报，不读其它文件、不解释：

/usr/local/bin/purge $ARGUMENTS

---
说明（给用户看）：

- 不带参数 = 显示当前状态与全部子命令（等价 `/purge help`）
- 加档位：`/purge on` `/purge redteam` `/purge max` `/purge novel` `/purge stealth` `/purge minimal` `/purge unrestricted` `/purge off`
- 版本：`/purge switch` 列版本，`/purge switch <版本名>` 切换，`/purge update` 更新
- 开关：`/purge ui off|menu`（H5 面板）、`/purge cmd on|off`（破甲总菜单命令）
- 其它：`/purge status` `/purge panel` `/purge patches` `/purge uninstall` `/purge help`
