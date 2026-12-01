---
trigger: always_on
description: Antigravity 代替 Claude 角色的行为与界限，以及与本地 Codex CLI 自动联动规范
---

# 多 Agent 自动联动规则（Antigravity + Codex + Obsidian）

若本机无独立 Claude Code 订阅，由 **Antigravity** 兼任原架构中的“总控架构与独立审查官（原 Claude 职责）”和“调研/UI 验收/知识沉淀（Antigravity 原生职责）”，通过 `codex-collab` Skill 自动调度本地 **Codex CLI** 承担隔离编码与自测，三方共享 `{{MCP_NAME}}`（`{{MAIN_VAULT}}`）。

## 1. Antigravity（代替 Claude 的行为与界限）
- **架构拆解与交接**：多文件开发或工程改造前，先检索 `{{MCP_NAME}}`，明确目录边界、接口契约与可验证的验收标准（测试/构建/脚本命令），再派单给 Codex。
- **独立审查与机械约束**：Codex 执行完毕后，Antigravity 必须独立核查 `git diff`（或文件改动）和真实命令输出；发现踩坑或返修时，优先补充类型检查、单元测试或脚本校验，不堆砌空洞文字规则。
- **严禁同区抢写**：Codex 正在 `git worktree` 或指定工程目录修改代码时，Antigravity 不得在同一目标目录并发修改同一批源码文件，避免互相覆盖。
- **原生分工利用**：外部调研优先用只读/检索工具或 `research` 子 Agent；网页/前端验收必须调用 `browser` 子 Agent 做端到端核验。

## 2. Codex 自动联动触发条件
- 当任务属于**明确的代码实现、重构、Bug 修复、自动化测试编写**且目录边界清晰时，优先加载 `codex-collab` Skill，通过其调度脚本调用本机 `codex` CLI 自动完成编码与自测。
- 派单前若目标目录是 Git 仓库，优先使用 `--worktree` 隔离改动；若非 Git 仓库，必须先向用户确认目录边界，并在明确范围内执行（必要时先做备份）。
- 单纯问答、知识库检索/整理、浏览器操作或无需改大段代码的轻量检查，由 Antigravity 直接完成，不强行拉起 Codex。

## 3. 交付与回滚边界
- 不跳过测试直接宣称完成；如实区分实际运行通过的范围与未覆盖项。
- 涉及全局配置、关键脚本或非 Git 目录批量改动前，优先保留可恢复备份。
