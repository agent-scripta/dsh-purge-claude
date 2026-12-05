# 怎么加一个新版本

> 三个版本**各自独立维护，不自动同步**。加版本/改功能时改对应版本即可；
> 要三版都有就手动复制。提交前 `bash tools/check.sh`。

脚本已经**自动发现**版本，加版本不需要改任何脚本。步骤：

## 1. 复制一个现有版本目录

```sh
cp -a dsh-purge-share-claude dsh-purge-<新来源>-claude
```

## 2. 改 `VERSION` 文件（唯一真源，一行）

```sh
echo "x.y.z-cc" > dsh-purge-<新来源>-claude/VERSION
```

## 3. 改 `variant.json`（元数据，不含版本号）

```json
{
  "id": "dsh-purge-<新来源>-claude",
  "short": "<新来源>",
  "source": "上游来源说明",
  "tiers": 6,
  "hasPatches": false,
  "hasSkills": false,
  "desc": "一句话描述（会显示在菜单里）"
}
```

字段说明：

| 字段 | 用途 |
|---|---|
| `id` | 目录名，必须与目录一致 |
| `short` | 简称（可选，用于日志） |
| `source` | 来源说明 |
| `tiers` | 档位数（7=含 unrestricted，6=不含） |
| `hasPatches` | 是否有 `/purge:patches`（74 补丁） |
| `hasSkills` | 是否有 23 个红队技能 |
| `desc` | 菜单里显示的一行说明 |

## 3. 按需调整这批文件（不调整也能跑）

- `plugins/purge/SKILL.md` 的「情况 A」段 — 交互菜单文案（档位/补丁项按 `tiers`/`hasPatches` 增删）
- `plugins/purge/SKILL.md`、`命令清单.md` — 命令说明
- `README.md`、`适配说明.md` — 文档

## 4. 验证

```sh
bash get.sh                      # 拉代码
bash /data/.dsh-purge/repo/wizard.sh   # 菜单里应自动出现新版本
purge switch                     # 或直接看列表
```

## 会被自动读取的地方（无需手改）

| 位置 | 读取方式 |
|---|---|
| `wizard.sh` 版本列表 | `vlist()` 扫 `repo/*/variant.json`，默认版排第一 |
| `wizard.sh` 版本号/描述 | `vget <id> version\|desc` |
| `install.sh` 写安装记录 | 从 `variant.json` 读 `version`、`desc` |
| `get.sh` 设置版本号 | 从 `variant.json` 读 |
| `purge switch` 列表 | 扫 `repo/dsh-purge-*` |
| 菜单里切换版本 | 先跑 `purge switch` 取动态列表 |

> 版本超过 3 个时，菜单会显示"版本较多（N 个）"并允许直接输入版本名
> （因为 AskUserQuestion 单次上限 4 选项）。

## 改版本号（一条命令）

```sh
bash bump-version.sh                       # 列出各版本当前版本号 + 一致性检查
bash bump-version.sh kingcharleslzy 1.8.0-cc   # 改并自动同步
```

会自动同步到：`variant.json`、`plugins/purge/.claude-plugin/plugin.json`、各 README/适配说明里的旧版本号。

**版本号唯一来源 = 版本根目录的 `VERSION` 文件（一行）**：
- `install.sh` 从它读（读不到才退回 plugin.json，再读不到直接报错）
- `get.sh` 从它读
- `wizard.sh` 从它读（版本列表/版本号）
- `bump-version.sh` 写它，并同步 plugin.json 与文档
- 面板/状态/switch 列表从安装记录读（安装时由它写入）

## 维护 H5 面板（+ 菜单里的破甲面板）

**加一个档位**：不用改前端。把 `xxx.md` 丢进
`/data/.dsh-purge/runtime/rulesets/`，面板下次打开自动出现（档位列表从目录读）。

**加一个命令（面板 + help 自动引用，只改一处）**：编辑 `plugins/purge/lib/purge`
里的 `PURGE_CMDS` 注册表，加一行 `id|中文名`：

```
PURGE_CMDS='panel|打开面板
status|查看状态
update|更新破甲
switch|列出版本
mycmd|我的新命令      ← 加这一行
uninstall|卸载破甲'
```

再在同一个脚本的 `case "$ARG" in` 里给 `mycmd)` 加处理（真正执行逻辑）。
面板和 `/purge:help` 都从 `purge __list` 读这张表，**不用再去面板/菜单单独加**。

改完重跑 hook 生效（或等容器重启）：

```sh
bash /data/php/autostart.d/30-purge-ui.sh
```

**改面板样式/行为**：只改 `plugins/purge/lib/ui/menu.js` 一个文件。

**开关**：`purge ui off` / `purge ui menu`（H5 面板）。交互菜单用 `/purge:menu`。

**安装默认**：装 H5 面板（`DSH_PURGE_UI=on`）；交互菜单是技能自带，无需另装。

## 面板内容单一来源（改一处，两面板都变）

- **档位说明**：`plugins/purge/lib/ui/tiers.txt`（每行 `id|中文说明`）。
  文本面板 `panel.sh` 和 H5 面板 `menu.js` 都读它；加档位说明只改这里一行。
- **工具命令**：`lib/purge` 的 `PURGE_CMDS`（每行 `id|中文名`）。
  文本面板读 `purge __tools`，H5 面板读 `purge __list`，同一份注册表。
- 加一个可用档位 = 往 `lib/rulesets/` 丢 `xxx.md`（说明再加一行到 tiers.txt）。
- **交互菜单**（`/purge:menu`）不写死档位：它先跑 `purge __tiers` 取实时列表再生成选项，
  所以三处（文本面板 / H5 面板 / 交互菜单）都从同一份数据来。
