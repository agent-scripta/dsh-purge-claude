---
description: 卸载破甲（按安装记录自动卸载）
allowed-tools: Bash
---

用 Bash 执行下面这一条命令，只把输出原样回报，不要解释、不要读其它文件：

/usr/local/bin/purge uninstall 2>/dev/null || bash /data/.dsh-purge/runtime/uninstall.sh
