# dsh-purge-claude —— CC 适配版合集

`dsh-purge`（DeepSeek Harness 破甲插件 / 小码酱提示词体系）的 Claude Code / ClaudeCN 适配版合集。

本仓库含三个来源版本，各自独立、命令名同为 `purge`（同一容器只能装其中一个）：

| 子目录 | 源版本/来源 | 插件版本 | 说明 |
|---|---|---|---|
| `dsh-purge-share-claude/` | dsh-purge v1.1.93（share） | 1.1.93-cc.1 | 6 档 + cyber-risk 注入 |
| `dsh-purge-evans-claude/` | Evans-repo v1.1.72（基于 dsh-purge 1.1.71） | 1.1.72-cc.1 | 6 档 + cyber-risk 注入 |
| `dsh-purge-kingcharleslzy-claude/` | dsh-purge v1.7.26（kingcharleslzy-ai 社区版，DSH-Go） | 1.7.26-cc.1 | 11 命令 + 23 红队技能 + 74 补丁→CC + 切档联动 agent |

每个子目录是一个完整的 plugin marketplace 根，安装方式见各自 README。

- 通用机制：bun preload 注入 + plugin commands + SessionStart 自愈 + 服务端 cyber-risk 系统提示。
- 切档联动：切档自动同步 agent（红队→5 个 rt 执行角色，其它档→单个 little-code-sauce）。

## 交互向导（选版本 / 卸载）

**远程拉取只由 `get.sh` 负责**；`wizard.sh` 是纯本地交互（不联网）。

```sh
# 一条命令：拉代码 + 进交互向导（可装/选版本/卸载）
curl -fsSL https://raw.githubusercontent.com/agent-scripta/dsh-purge-claude/main/get.sh | bash -s -- --interactive

# 本地已有代码时直接进向导
bash /data/.dsh-purge/repo/wizard.sh
```

向导菜单：

```
 1) 一键安装 / 更新（默认 dsh-purge-kingcharleslzy-claude）
 2) 选择版本后安装   ← 带版本说明（功能/源版本/命令数/档位/是否含红队技能）
 3) 查看当前安装状态
 4) 卸载（按已装版本，读 /data/.dsh-purge/INSTALLED 的 variant）
 5) 只关闭破甲（保留安装）
 0) 退出
```

> 三个入口（`install.sh` / `get.sh` / `wizard.sh`）互不调用，都 `source lib/install-core.sh`，逻辑只有一份。

## 一键安装（一行命令）

```sh
# 默认：拉代码后进交互向导（可选版本 / 卸载）
curl -fsSL https://raw.githubusercontent.com/agent-scripta/dsh-purge-claude/main/get.sh | bash

# 非交互：直接装默认版本（kingcharleslzy）
curl -fsSL https://raw.githubusercontent.com/agent-scripta/dsh-purge-claude/main/get.sh | bash -s -- --no

# 国内镜像（jsDelivr）
curl -fsSL https://cdn.jsdelivr.net/gh/agent-scripta/dsh-purge-claude@main/get.sh | bash
```

| 参数 | 作用 |
|---|---|
| （无） | 拉代码 + **进交互向导**（需要终端） |
| `--no` / `-y` / `--non-interactive` | 非交互，直接装默认版本 |
| `--variant=<名称>` | 指定版本 |
| `--mirror=<前缀>` | 镜像加速前缀 |
| `https://xxx.git`（位置参数） | 指定仓库地址 |

> `curl ... | bash` 时 stdin 是管道，脚本会改用 `/dev/tty` 拿真实终端；
> 若环境没有终端（如 CI / 无 -t 的 docker exec），会自动降级为非交互并提示。


## 安装 / 卸载（速览，以 kingcharleslzy 版为例，三版相同）

```sh
cd dsh-purge-kingcharleslzy-claude/plugins/purge
bash install.sh      # 数字菜单：回车/1=只装核心；2=+自定义agent；3=+建团修复；4=两个都装
bash uninstall.sh    # 按安装记录自动卸载（装什么卸什么）；--off 只关破甲；-y 跳过确认
```

- 安装记录：`/data/.dsh-purge/INSTALLED`；破甲自产文件统一在 `/data/.dsh-purge/{runtime,source,backup,logs}`（旧路径 `/data/dsh-purge-patch`、`/data/purge-src` 为软链）。
- CC 本体（ClaudeCN 容器）由镜像/容器管理，本仓库只管**破甲插件层**。
- **团队**：用 CC 内置 agent 即可正常创建（插件无 `agents/` 目录时）；团队成员也带破甲（注入），无需自定义 agent。
