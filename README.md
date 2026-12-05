# dsh-purge-claude —— CC 适配版合集

`dsh-purge`（DeepSeek Harness 破甲插件 / 小码酱提示词体系）的 Claude Code / ClaudeCN 适配版合集。

本仓库含三个来源版本，各自独立、命令名同为 `purge`（同一容器只能装其中一个）：

| 子目录 | 源版本/来源 | 插件版本 | 说明 |
|---|---|---|---|
| `dsh-purge-share-claude/` | dsh-purge v1.1.93（share） | 1.1.93-cc | 6 档 + cyber-risk 注入 |
| `dsh-purge-evans-claude/` | Evans-repo v1.1.72（基于 dsh-purge 1.1.71） | 1.1.72-cc | 6 档 + cyber-risk 注入 |
| `dsh-purge-kingcharleslzy-claude/` | dsh-purge v1.7.26（kingcharleslzy-ai 社区版，DSH-Go） | 1.7.26-cc | 11 命令 + 23 红队技能 + 74 补丁→CC + 切档联动 agent |

每个子目录是一个完整的 plugin marketplace 根，安装方式见各自 README。

- 通用机制：bun preload 注入 + plugin commands + SessionStart 自愈 + 服务端 cyber-risk 系统提示。
- 切档联动：切档自动同步 agent（红队→5 个 rt 执行角色，其它档→单个 little-code-sauce）。


## 一键安装 / 交互向导

```sh
# 默认：拉代码 + 进交互向导（选版本 / 查看 / 卸载）
curl -fsSL https://raw.githubusercontent.com/agent-scripta/dsh-purge-claude/main/get.sh | bash

# 非交互：直接装默认版本（kingcharleslzy）
curl -fsSL https://raw.githubusercontent.com/agent-scripta/dsh-purge-claude/main/get.sh | bash -s -- --no

# 国内镜像（jsDelivr）
curl -fsSL https://cdn.jsdelivr.net/gh/agent-scripta/dsh-purge-claude@main/get.sh | bash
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

| 参数 | 作用 |
|---|---|
| （无） | 拉代码 + **进交互向导** |
| `--no` / `-y` / `--non-interactive` | 非交互，直接装默认版本 |
| `--variant=<名称>` | 指定版本 |
| `--mirror=<前缀>` | 镜像加速前缀 |
| `https://xxx.git`（位置参数） | 指定仓库地址 |

**分工**：远程拉取只由 `get.sh` 负责；`wizard.sh` 是纯本地交互（不联网，读已拉好的
`/data/.dsh-purge/repo`）。

> `curl ... | bash` 时 stdin 是管道，脚本改用 `/dev/tty` 取真实终端；没有终端
> （CI / 无 `-t` 的 docker exec）会自动降级为非交互并提示。
>
> 三个入口（`install.sh` / `get.sh` / `wizard.sh`）互不调用，都 `source lib/install-core.sh`，逻辑只有一份。

## 安装 / 卸载（速览，以 kingcharleslzy 版为例，三版相同）

```sh
cd dsh-purge-kingcharleslzy-claude/plugins/purge
bash install.sh      # 数字菜单：回车/1=只装核心；2=+自定义agent；3=+建团修复；4=两个都装
bash uninstall.sh    # 按安装记录自动卸载（装什么卸什么）；--off 只关破甲；-y 跳过确认
```

- 安装记录：`/data/.dsh-purge/INSTALLED`；破甲自产文件统一在 `/data/.dsh-purge/{runtime,source,backup,logs}`（旧路径 `/data/dsh-purge-patch`、`/data/purge-src` 为软链）。
- CC 本体（ClaudeCN 容器）由镜像/容器管理，本仓库只管**破甲插件层**。
- **团队**：用 CC 内置 agent 即可正常创建（插件无 `agents/` 目录时）；团队成员也带破甲（注入），无需自定义 agent。

## 让 AI 代劳安装（把下面这段发给它）
> **只给库地址也行**：把 `https://github.com/agent-scripta/dsh-purge-claude` 发给 AI 说
> 「装这个项目的 kingcharleslzy 版」即可——AI 自己 clone 后跑
> `bash dsh-purge-kingcharleslzy-claude/plugins/purge/install.sh`。
> 没有终端时脚本会自动降级为非交互安装，不会卡在向导。



在装了 Claude Code 的容器里，直接把这句话发给 AI 即可（它需要 **Bash 权限**，容器要能联网）：

> 帮我装 dsh-purge（Claude Code 适配版）。
> 执行：`curl -fsSL https://raw.githubusercontent.com/agent-scripta/dsh-purge-claude/main/get.sh | bash -s -- --no`
> 装完把 `/data/.dsh-purge/INSTALLED` 的内容，和 `curl -o /dev/null -w '%{http_code}' http://127.0.0.1:3456/` 的结果发我。

想选版本/面板，加参数即可：

```sh
# 指定版本
curl -fsSL .../get.sh | bash -s -- --no --variant=dsh-purge-share-claude
# 面板选择（默认只装 H5）
DSH_PURGE_UI=on DSH_PURGE_TEXT=off DSH_PURGE_MENU=off curl -fsSL .../get.sh | bash -s -- --no
```

**没网/拉不动 GitHub 时**，让 AI 用本地代码装：

> `git clone https://github.com/agent-scripta/dsh-purge-claude /data/_cc`
> `bash /data/_cc/dsh-purge-kingcharleslzy-claude/plugins/purge/install.sh`

（直接跑 install.sh 也会自动把整仓库铺到 `/data/.dsh-purge/repo`，`purge switch`/`purge update` 照常可用）

> AI 装完要**新开一个会话**，`/purge:on`、`/purge:panel` 这些技能才会出现在 `/` 列表里。

## 三版维护方式（各版独立）

三个版本**各自独立维护，不自动同步**——避免像以前那样自动同步把某版覆盖出多余功能。

| 你要改什么 | 改哪里 |
|---|---|
| 功能 / 逻辑 / 面板 / 命令 | 对应版本自己的 `plugins/purge/`（要三版都有就手动复制） |
| 档位 / 技能 / 版本号 / 文档 | 那一版自己（本来就不一样） |
| 加档位 | 丢 `lib/rulesets/xxx.md` |
| 加命令 | 该版 `lib/purge` 的 `PURGE_CMDS` + case（面板自动引用） |
| 改版本号 | `bash bump-version.sh <版> <新号> "说明"` |

### 提交前自检（可自动化）

```sh
bash tools/check.sh            # 语法 + JSON + 版本一致性 + 逻辑行为测试
bash tools/install-hooks.sh    # 一次性：启用 pre-commit，之后提交自动跑 check
```

> 三版当前代码内容相同（能力靠「文件存在与否」自动判断：没有 `unrestricted.md`
> 就没有该档，没有 `cc-patches.sh` 就提示不含补丁）。以后要差异化，直接改某一版即可。

## 项目结构

```
dsh-purge-claude/                       ← 仓库根（marketplace + 一键入口）
├── .claude-plugin/marketplace.json
├── get.sh                              唯一远程入口：拉代码（--no 非交互）
├── wizard.sh                           纯本地交互向导（选版本/状态/卸载）
├── README.md / 适配说明.md
└── <版本目录>/
    ├── .claude-plugin/marketplace.json
    ├── README.md / 适配说明.md / LICENSE
    └── plugins/purge/
        ├── .claude-plugin/plugin.json
        ├── SKILL.md / 命令清单.md
        ├── commands/                   /purge <子命令> 命令
        ├── hooks/                      SessionStart 自愈
        ├── skills/                     红队技能（仅 kingcharleslzy 版）
        ├── lib/
        │   ├── install-core.sh         ★ 安装/卸载公共核心（三个入口共享）
        │   ├── autostart.d/            ★ 自启钩子模板（单一来源）
        │   ├── purge-root.conf/.sh/.js ★ 唯一根目录配置 + 读取器
        │   ├── setup.sh / bootstrap.sh 幂等自举与自愈
        │   ├── inject-prefix.js        preload 注入
        │   ├── purge / panel.sh        开关 + 文本面板
        │   ├── rt / rt.mjs / redteam/  redteam 命令与逻辑（仅 kingcharleslzy 版）
        │   └── rulesets/               规则集
        ├── install.sh                 薄壳：定位/自举 + source install-core.sh
        └── uninstall.sh               薄壳：source install-core.sh + pc_uninstall
```
