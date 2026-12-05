# 维护手册（MAINTAINING）

给以后改这个项目的人（包括未来的自己）。核心一句话：
**代码只有一份在 `common/`，内容各版各管；改代码 → sync + check，改内容 → 单独改。**

---

## 1. 仓库结构

```
cc-adapters/                       ← 仓库根（marketplace + 一键入口 + 维护工具）
├── get.sh                         唯一远程入口（默认交互向导，--no 非交互）
├── wizard.sh                      本地交互向导（选版本/状态/卸载）
├── bump-version.sh                改版本号（自动写 CHANGELOG）
├── CHANGELOG.md                   变更记录
├── README.md / MAINTAINING.md
├── common/                        ★ 三版公共代码的唯一源码（13 个文件）
│   ├── install.sh / uninstall.sh
│   ├── lib/{install-core.sh, purge, purge-root.conf, agent-link.js, ...}
│   ├── lib/ui/{hook.sh, menu.js, tools.txt}
│   └── commands/purge.md
├── tools/
│   ├── sync-common.sh             common → 三版（--check 只查漂移）
│   ├── check.sh                   shell/JS/JSON/三版一致性 一键自检
│   └── install-hooks.sh           启用 pre-commit 钩子
├── .githooks/pre-commit           提交前跑 check.sh
└── dsh-purge-{kingcharleslzy,share,evans}-claude/   ← 三个版本
    ├── VERSION                    版本号（唯一真源，一行）
    ├── variant.json               元数据（id/short/版本描述/档位数/是否有补丁技能）
    ├── plugins/purge/             插件本体（代码来自 common + 本版内容）
    └── README.md / 适配说明.md
```

---

## 2. 代码 vs 内容（最重要）

### 代码：三版必须一致，源自 `common/`

`install.sh`、`uninstall.sh`、`lib/install-core.sh`、`lib/purge`、
`lib/purge-root.conf`、`lib/agent-link.js`、`lib/preload_add.ts`、`lib/repatch-cli.js`、
`lib/autostart.d/10-dsh-purge.sh`、`lib/ui/{hook.sh,menu.js,tools.txt}`、`commands/purge.md`

> **改法**：只改 `common/` 里的文件 → `bash tools/sync-common.sh` → 三版自动更新。

### 内容：各版本本来就不同，同步绝不碰

| 文件/目录 | kingcharleslzy | share | evans |
|---|---|---|---|
| `VERSION` | 1.7.26-cc | 1.1.93-cc | 1.1.72-cc |
| `variant.json` | 功能最全 | 轻量 | 轻量 |
| `lib/rulesets/` | 7 档（含 unrestricted） | 6 档 | 6 档 |
| `skills/` | 23 个红队技能 | 无 | 无 |
| `lib/cc-patches.sh` / `CC-PATCHES.md` | 有（74 补丁） | 无 | 无 |
| `lib/redteam/` | 有 | 无 | 无 |
| `SKILL.md` / `README.md` / `lib/panel.sh` | 各写各的 | 各写各的 | 各写各的 |

> **改法**：只改对应那一版，**不要**跑 sync。

---

## 3. 常用维护流程

### 改功能 / 修 bug（代码）

```sh
vim common/lib/purge            # 或 common/lib/ui/menu.js 等
bash tools/sync-common.sh       # 同步到三版
bash tools/check.sh             # 自检
git add -A && git commit -m "..."   # 钩子会再跑一次 check
```

### 加一个档位（0 代码）

1. 把 `xxx.md` 放进该版本的 `lib/rulesets/`
2. （安装后生效位置是 `/data/.dsh-purge/runtime/rulesets/`）
3. 用户直接用 `/purge xxx`，面板档位列表自动出现

### 加一个命令（面板 + help 自动引用，一处）

编辑 `common/lib/purge`：

```bash
PURGE_CMDS='panel|打开面板
status|查看状态
...
mycmd|我的新命令      # ← 加一行
uninstall|卸载破甲'
```

再在同一脚本的 `case "$ARG" in` 里给 `mycmd)` 加处理逻辑。
面板和 `/purge help` 都从 `purge __list` 读这张表，自动出现。然后 `sync-common.sh`。

### 加一个版本

1. `cp -a dsh-purge-share-claude dsh-purge-<来源>-claude`
2. 改新目录的 `VERSION`（一行）和 `variant.json`（id/short/desc/tiers/hasPatches/hasSkills）
3. 按需改该版 `lib/rulesets/`、`skills/`
4. `python3 -c "json.load(open('.../variant.json'))"` 校验，然后提交
（详见 `ADDING-VERSION.md`）

### 改版本号

```sh
bash bump-version.sh <版简称> <新版本号> "本次改了什么"
```

会同步：`VERSION`、`plugin.json`、文档里的旧版本号，并在 `CHANGELOG.md` 顶部加一条。

---

## 4. 工具速查

| 命令 | 作用 |
|---|---|
| `bash tools/sync-common.sh` | common → 三版 |
| `bash tools/sync-common.sh --check` | 只查三版是否与 common 一致 |
| `bash tools/check.sh` | shell 语法 + JS 语法 + JSON + 三版一致性 |
| `bash tools/install-hooks.sh` | 启用 pre-commit（一次性） |
| `bash bump-version.sh` | 列版本 / 改版本（带 CHANGELOG） |

---

## 5. 运行时概念（容器里）

- 统一根目录 `/data/.dsh-purge/{runtime,source,backup,logs,repo}`
- 唯一配置 `lib/purge-root.conf`（内容 `/data/.dsh-purge`），`purge-root.sh/.js` 读取
- 安装记录 `/data/.dsh-purge/INSTALLED`（version/date/variant/tier/agents/teams_fix）
- 自启钩子 `/data/php/autostart.d/`：`10-dsh-purge.sh`、`20-dsh-purge-teams-fix.sh`、`30-purge-ui.sh`、`dsh-purge-root.conf`
- H5 面板开关：`/data/.dsh-purge/runtime/.ui-mode`（`menu`/`off`）；容器 bun 带 preload，注入脚本须落盘执行
- 命令开关：`purge cmd on|off`（移走/恢复 `commands/purge-menu.md`）
- 改前端需 unsealed（hook 自动删 `frontend-integrity.json`），改完需重启容器让 gate 不 arm

---

## 6. 提交前检查清单

- [ ] 改了代码 → 跑过 `tools/sync-common.sh`
- [ ] 跑过 `tools/check.sh` 全绿
- [ ] 版本变了 → 用 `bump-version.sh`（自动 CHANGELOG）
- [ ] 只改内容 → 确认没误同步别的版本
- [ ] 三版 `VERSION` / `variant.json` 与 `plugin.json` 一致
