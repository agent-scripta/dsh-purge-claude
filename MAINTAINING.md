# 维护手册（MAINTAINING）

给以后改这个项目的人（包括未来的自己）。核心一句话：
**三个版本各自独立维护，不自动同步；改哪版就改哪版，提交前跑 `tools/check.sh`。**

---

## 1. 仓库结构

```
cc-adapters/                       ← 仓库根（marketplace + 一键入口 + 维护工具）
├── get.sh                         唯一远程入口（默认交互向导，--no 非交互）
├── wizard.sh                      本地交互向导（选版本/状态/卸载）
├── bump-version.sh                改版本号（自动写 CHANGELOG）
├── CHANGELOG.md                   变更记录
├── README.md / MAINTAINING.md
├── tools/
│   ├── check.sh                   语法/JSON/版本一致性/逻辑测试 一键自检
│   ├── test-logic.sh              purge 行为测试（各版能力差异）
│   └── install-hooks.sh           启用 pre-commit 钩子
├── .githooks/pre-commit           提交前跑 check.sh
└── dsh-purge-{kingcharleslzy,share,evans}-claude/   ← 三个版本（各自独立）
    ├── VERSION                    版本号（唯一真源，一行）
    ├── variant.json               元数据（id/short/版本描述/档位数/是否有补丁技能）
    ├── plugins/purge/             插件本体（代码 + 本版内容，改哪版改哪版）
    └── README.md / 适配说明.md
```

---

## 2. 各版独立维护（最重要）

**三个版本不自动同步。** 改哪个版本就改哪个版本的 `plugins/purge/`。

- 想让三版都有同一个功能：改完一版，**手动**把文件复制到另外两版（或用 diff 对照）
- 内容（档位/技能/版本号/文档）本来就不同，各管各的
- 系统不会再自动覆盖任何版本的文件

> 历史教训：曾经做过 `common/` 单源自动同步，结果把 share/evans 覆盖出
> `unrestricted`、`patches` 等它们没有的能力。现在改为各版独立，宁可手动也不误伤。

### 三版当前的能力差异（靠「文件存在与否」自动判断，不是 if 版本名）

| 能力 | 判断依据 | kc | share | evans |
|---|---|---|---|---|
| 某档位是否存在 | `lib/rulesets/<name>.md` | 7 档 | 6 档 | 6 档 |
| 补丁系统 | `lib/cc-patches.sh` | 有 | 无 | 无 |
| 红队技能 | `skills/` 目录 | 23 | 0 | 0 |
| 版本号 | `VERSION` | 1.7.26-cc | 1.1.93-cc | 1.1.72-cc |

新增功能时，把差异做成「文件存在与否」的判断，别写 `if 版本名`。

## 3. 常用维护流程

### 改功能 / 修 bug（代码）

```sh
vim dsh-purge-<版本>/plugins/purge/lib/purge     # 改哪版改哪版
bash tools/check.sh                              # 自检
git add -A && git commit -m "..."                # 钩子会再跑一次 check
```

要三版同步：改完一版后手动复制到另外两版，再跑 `tools/check.sh`。

### 加一个档位（0 代码）

1. 把 `xxx.md` 放进该版本的 `lib/rulesets/`
2. （安装后生效位置是 `/data/.dsh-purge/runtime/rulesets/`）
3. 用户直接用 `/purge:<子命令>`，面板档位列表自动出现

### 加一个命令（面板 + help 自动引用，一处）

编辑对应版本的 `plugins/purge/lib/purge`：

```bash
PURGE_CMDS='panel|打开面板
status|查看状态
...
mycmd|我的新命令      # ← 加一行
uninstall|卸载破甲'
```

再在同一脚本的 `case "$ARG" in` 里给 `mycmd)` 加处理逻辑。
面板和 `/purge:help` 都从 `purge __list` 读这张表，自动出现。保存即可（面板下次打开自动引用）。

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
- 交互菜单已并入 `/purge:menu`（由 SKILL.md 的 AskUserQuestion 段实现，无需命令开关）
- 改前端需 unsealed（hook 自动删 `frontend-integrity.json`），改完需重启容器让 gate 不 arm

---

## 6. 提交前检查清单

- [ ] 跑过 `tools/check.sh` 全绿
- [ ] 版本变了 → 用 `bump-version.sh`（自动 CHANGELOG）
- [ ] 需要三版都有 → 手动复制到另外两版（不自动同步）
- [ ] 三版 `VERSION` / `variant.json` 与 `plugin.json` 一致

---

## 7. 版本差异怎么处理

差异**用能力检测表达**（文件存在与否），不要 `if 版本名`，也不要靠自动同步：

| 差异 | 处理 |
|---|---|
| 档位数量不同 | `[ -f "$BASE/rulesets/$ARG.md" ]` 才当档位；没有就报「未知子命令」 |
| 补丁系统只有 kc 有 | `patches)` 先查 `cc-patches.sh`，没有就提示「本版本不含补丁系统」 |
| 技能数量不同 | 从 `skills/` 目录读，不硬编码 |
| 版本号/描述不同 | 各版 `VERSION` + `variant.json` |

新增第四版：放/不放对应文件即可，公共代码不用改。
