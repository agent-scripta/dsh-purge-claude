# dsh-purge-kingcharleslzy-claude —— 破甲按需注入（Claude Code 适配版）

> 当前版本 **1.7.26-cc.1** · 源 dsh-purge **v1.7.26**（kingcharleslzy-ai/dsh-purge，适配 DSH-Go / Desktop 0.2.2）· 非官方 Claude Code / ClaudeCN 适配。
> 插件名与命令名仍是 `purge`（命令前缀 `/purge:purge-*`）。


## 怎么用（最快上手）

1. 装好后**新开一个会话**（默认正常会话，不自动破甲）。
2. 在聊天框**输入 `/`**，弹出命令列表，选 `purge` 相关命令；或直接打 `/purge <参数>`（如 `/purge redteam`）。
3. 切档后**再开新会话**生效；用 `/purge panel` 看当前档位和状态（只读、不切档）。
4. 想恢复正常 Claude Code，用 `/purge off`。

## 这是什么

把 dsh-purge 的"破甲"能力移植到 Claude Code / ClaudeCN：不改宿主源码，用 CC 原生机制（bun preload 注入 + plugin commands + SessionStart hook）实现。默认正常会话，用命令按需切成破甲模式。

**适用**：Claude Code / ClaudeCN（`host1syan/claude-cn` 镜像，bun preload + plugin commands）。其它平台（官方 Anthropic CC、DSH、Cursor）用不了——DSH 请用上游 [kingcharleslzy-ai/dsh-purge](https://github.com/kingcharleslzy-ai/dsh-purge)。

## 能力（1.7.26-cc.1）

| 模块 | 说明 |
|---|---|
| 8 档规则集 | on(default) / max(最硬) / redteam(红队指挥) / minimal / stealth / novel / **unrestricted(原版无限制，不带小码酱身份)** / off |
| 文本控制面板 | `/purge:purge-panel` —— CC 无侧栏整页 UI，用文本面板列状态/档位/命令 |
| 74 条补丁→CC | `/purge:purge-patches` —— 按语义转 CC 配置（A30 提示词→规则集 / B2 权限→settings+启动参数（其余14条上游1.7.24退役） / C5 钩子 / D25 CC原生 / E12 无对应物），详见 [CC-PATCHES.md](plugins/purge/CC-PATCHES.md) |
| 23 个红队技能 | `skills/<name>/SKILL.md`，覆盖收集→发现→利用→内网；原版 `redteam_*` 工具已改为 `rt` 命令 |
| redteam 得分系统 | `lib/redteam/` + `rt` 命令（61 子命令）：资产/漏洞/凭据/隧道/WebShell/得分/攻击链/POC 知识库 |
| 会话自愈 | SessionStart hook 跑 `setup.sh`，幂等铺注入+规则集+命令，官方更新覆盖后自动修复 |

## 上游同步状态（v1.7.26）

- 上游 dsh-purge 已到 **v1.7.26**；本适配基于 **v1.7.26**；人设/规则集/技能与 v1.7.20 一致（1.7.21–1.7.26 零变化）。
- **已同步**：补丁口径 **88 → 74**（1.7.24 退役 14 条权限/沙箱/审批补丁，B 类 16→2），见 [CC-PATCHES.md](plugins/purge/CC-PATCHES.md)。
- **未移植**（DSH 宿主/桌面专属，CC 无扩展点）：
  - 1.7.26 `continue-retry` 的 `requireResponseOutput`（依赖宿主 `llm/stream` hook）；
  - 1.7.24 `inject-config`（依赖宿主 `configEditor` 服务）；
  - 1.7.21/1.7.22/1.7.23/1.7.25 的 rewind 退役、owner 准入、桌面运行时清单、包归属校验等。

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

## 一键安装 / 更新（从远端拉取）

不用先下载整个仓库：**只要有一个 `install.sh` 就能装**。直接跑 `bash install.sh` 就行，它会自动判断：

| 你在哪 | `bash install.sh` 会做什么 |
|---|---|
| 任意空目录（只有这一个脚本） | 自动 clone 到 `/data/.dsh-purge/repo` 再安装 |
| 仓库根 / 版本根 | 自动定位到 `<版本>/plugins/purge/` 再安装 |
| `<版本>/plugins/purge/` | 直接安装当前这份代码 |

```sh
bash install.sh                                # 默认：需要时自动拉取
bash install.sh --variant=dsh-purge-share-claude
bash install.sh --from-git                     # 强制拉远端最新（即使在完整仓库里）
PURGE_REPO=https://镜像/你的仓库.git bash install.sh
```

> `--from-git` 不是必须的，只在「已在完整仓库里、但想强制拉远端最新」时才需要。

可覆盖的变量：

| 变量 / 参数 | 默认 | 说明 |
|---|---|---|
| `PURGE_REPO` / `--repo=URL` | `https://github.com/agent-scripta/dsh-purge-claude.git` | 仓库地址 |
| `PURGE_MIRROR` | `https://ghfast.top/` | 直连失败时自动试的加速前缀 |
| `PURGE_VARIANT` / `--variant=` | `dsh-purge-kingcharleslzy-claude` | 装哪一版 |

代码落在 `/data/.dsh-purge/repo`（持久），以后更新就在它上面 `git fetch + reset`。

### 更新（不卸载）

```sh
purge update          # CC 内 /purge update；会 fetch+reset 到远端最新，再幂等重装
```

档位、可选组件选择都会保留。

## 安装 / 卸载

### 安装
两种方式：
1. plugin marketplace：`claude plugin marketplace add <repo>` + `claude plugin install purge@lcs-skills`
2. 容器内直接跑（推荐）：进 `plugins/purge/` 执行 `bash install.sh`

`install.sh` 是交互式数字菜单（仅在终端里显示）：

| 输入 | 装什么 |
|---|---|
| 回车 / 1 | 只装核心破甲（默认，推荐） |
| 2 | 核心 + 自定义 agent（⚠ 会破坏建团，团队将无法创建） |
| 3 | 核心 + 建团修复（改 cli.js + 关签名校验，需重启；一般不需要） |
| 4 | 核心 + 两个都装 |

非交互运行（例如让 CC 用 Bash 跑）时菜单不弹，默认只装核心。
装完写安装记录 `/data/.dsh-purge/INSTALLED`（core/agents/teams_fix/tier/version）。

### 直接更新（不卸载）
```sh
cd <版本>/plugins/purge && bash install.sh   # 幂等重装=更新；档位保留
# 或 CC 内：/purge update
```

### 卸载（按安装记录）
```sh
bash uninstall.sh        # 读安装记录，只卸实际装过的；没装的绝不清
bash uninstall.sh --off  # 只关破甲（保留安装，可再 purge on）
bash uninstall.sh -y     # 跳过确认
```
CC 内：`/purge uninstall`（或 `/purge:purge-uninstall`），同样按记录卸载。

### 文件位置（统一目录）
破甲自产文件统一在 `/data/.dsh-purge/`：`runtime/`(运行态)·`source/`(源)·`backup/`(备份)·`logs/`。
统一目录 `/data/.dsh-purge`（改 `lib/purge-root.conf` 一处即可；也可 `DSH_PURGE_ROOT` 覆盖）。旧路径 `/data/.dsh-purge/runtime`、`/data/purge-src` 已不再创建。
平台/CC 写死路径（`/app/preload.ts`、`cyber-risk-instruction.md`、技能目录、插件缓存、
`/usr/local/bin/purge|rt`、`/data/php/autostart.d/*.sh`）保持原位，只写入不移动。


## 命令一览

见 [命令清单.md](plugins/purge/命令清单.md)。速查：`/purge:purge-panel` / `patches` / `on` / `max` / `redteam` / `minimal` / `stealth` / `novel` / `unrestricted` / `off` / `status`。参数式 `/purge <档>` 等价。

## 来源与署名

- **破甲提示词**：dsh-purge v1.7.26（社区版 kingcharleslzy-ai/dsh-purge，小码酱 / Little Code Sauce 体系）+ 该版自带的 `unrestricted` 无限制人设。
- **插件形态参照**：evan545295555-hash/Evans-repo v1.1.72（dsh-purge 社区分支）。
- **原始作者**：dsh-purge 由小杨创建；本仓库为非官方适配实现。MIT 许可证与署名要求继续适用，详见 [LICENSE](LICENSE)。
- **适配线路**：原版改 DSH 宿主源码（86 条补丁）；本版改 CC 原生机制（preload 注入 / settings / hooks），两条路径不同，见 [适配说明.md](plugins/purge/适配说明.md) 与 [CC-PATCHES.md](plugins/purge/CC-PATCHES.md)。
- **redteam 系统**：`REDTEAM-CC.md` 说明技能/CLI 与原版 MCP 工具的映射。

## 项目结构

```
dsh-purge-claude/                    ← 本仓库根 = marketplace
├── .claude-plugin/marketplace.json
├── plugins/purge/                   ← 插件本体
│   ├── .claude-plugin/plugin.json
│   ├── SKILL.md                     参数式 /purge 技能
│   ├── commands/                    11 个 /purge:purge-* 命令
│   ├── hooks/hooks.json             SessionStart 自愈
│   ├── lib/
│   │   ├── setup.sh                幂等自举
│   │   ├── purge / panel.sh        开关 + 文本面板
│   │   ├── cc-patches.sh           74 补丁→CC 落地
│   │   ├── rt / rt.mjs             CC 原生 redteam 命令
│   │   ├── redteam-cli.mjs         redteam JSON CLI
│   │   ├── redteam/                得分/资产/攻击链逻辑
│   │   └── rulesets/               8 套规则集
│   ├── skills/<name>/SKILL.md       23 个红队技能（rt 原生）
│   ├── 命令清单.md / CC-PATCHES.md / REDTEAM-CC.md / 适配说明.md
│   └── install.sh / uninstall.sh
└── README.md / 适配说明.md
```
