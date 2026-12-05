# 变更记录

## 修复（三版）
- 切版本后 runtime 残留旧版产物（cc-patches.sh / redteam）导致 share/evans 误用 kc 的补丁系统
  → 安装前清理版本专属 runtime 产物；`purge patches` 门禁改看当前版本源码
- evans 的 setup 只在「首次运行」铺文件，从别的版本切过去时 rulesets 不铺（档位=0）
  → 改为每次幂等铺设

## 1.7.26-cc / 1.1.93-cc / 1.1.72-cc
- 三版统一版本号格式（去 .1），版本号集中到各版 `VERSION` 文件，`bump-version.sh` 一键改
- 抽 `lib/install-core.sh` 公共核心；`install/get/wizard` 都 source 它，互不调用
- 根目录统一 `/data/.dsh-purge`，单一配置 `lib/purge-root.conf`
- 一键安装 `get.sh`（默认进交互向导，`--no` 非交互）；交互向导支持选版本/状态/卸载
- 版本自动发现（`variant.json`），加版本只需放目录
- H5 破甲面板（+ 菜单里的破甲面板，弹框内子页），零外部请求、可开关
- 破甲总菜单命令 `/purge:purge-menu`（AskUserQuestion 分层菜单），可开关
- 单入口命令 `/purge <子命令>` + 自说明 help；档位动态（丢 md 即用）；面板命令注册表 `PURGE_CMDS`
- 安装可选组件：H5 面板 / 破甲总菜单命令 / 都装 / 都不装（默认 H5 面板）
- 维护工具：`tools/sync-common.sh`（common/ 单源同步）、`tools/check.sh`（全量自检）
