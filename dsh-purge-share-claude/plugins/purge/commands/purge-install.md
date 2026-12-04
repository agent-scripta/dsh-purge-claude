---
description: 安装破甲（CC 在当前容器内自己执行）
allowed-tools: Bash
---

用 Bash 执行下面这一条命令，只把输出原样回报，不要解释、不要读其它文件：

/usr/local/bin/purge install 2>/dev/null || { for d in /data/.dsh-purge/source/plugins/purge /data/purge-src/plugins/purge /data/*/plugins/purge; do [ -f "$d/install.sh" ] && { bash "$d/install.sh"; break; }; done; }
