---
name: codex-collab
description: >-
  Use this skill when Antigravity (acting as architect and reviewer in place of Claude)
  needs to automatically dispatch coding, refactoring, testing, or code-review subtasks
  to the local Codex CLI (`codex exec`) in an isolated git worktree or confirmed directory,
  then inspect the output and verify before archiving to {{MCP_NAME}}.
---

# Codex 自动联动协作技能（Antigravity + Codex + Obsidian）

## 适用场景
- 多文件编码实现、功能开发、重构、Bug 修复、补写单元测试。
- 需要让 Codex 在独立 `git worktree` 或明确确认的目录中工作，再由 Antigravity 独立审查验收。
- **不适用**：纯问答、Obsidian 笔记检索/整理、浏览器 UI 操作、或只需读 1-2 个文件就能回答的问题。

## 标准执行流程

1. **先查库定边界（Antigravity 主控）**
   - 先检索 `{{MCP_NAME}}`（`{{MAIN_VAULT}}`），确认无冲突历史约束。
   - 确认目标目录 `WorkDir` 边界：若目标已是 Git 仓库，优先启用 `-UseWorktree`；若非 Git 仓库，先向用户确认目录范围。

2. **写清任务书再派单**
   - 将任务书写入临时文件，必须包含：
     - 目标与禁止修改的范围（Directory Boundary）
     - 关键接口/行为要求
     - 必须运行并汇报结果的检查命令（测试、构建或脚本）
   - 注意：**Codex 作为执行端时，不主动修改 `{{MAIN_VAULT}}`**，由 Antigravity 验收后统一归档。

3. **调用调度脚本执行 Codex**
   - 编码与自测模式（Git 仓库推荐加 `-UseWorktree`）：
     ```powershell
     powershell -ExecutionPolicy Bypass -File "$HOME\.gemini\config\skills\codex-collab\scripts\run-codex.ps1" `
       -WorkDir "<TARGET_DIR>" `
       -TaskFile "<TASK_FILE>" `
       -Mode workspace-write `
       -UseWorktree
     ```
   - 非 Git 目录（仅在用户已确认目录边界时加 `-AllowNonGit`）：
     ```powershell
     powershell -ExecutionPolicy Bypass -File "$HOME\.gemini\config\skills\codex-collab\scripts\run-codex.ps1" `
       -WorkDir "<TARGET_DIR>" `
       -TaskFile "<TASK_FILE>" `
       -Mode workspace-write `
       -AllowNonGit
     ```
   - 只读代码审查 / 诊断：`-Mode read-only`（或 `-Mode review` 检查当前仓库变更）。

4. **Antigravity 独立验收与沉淀（代替 Claude Review）**
   - 读取脚本生成的输出文件与对应工作区/worktree 的 `git status`、`git diff`。
   - 独立复跑关键测试或用 `browser` 子 Agent 验收前端效果。
   - 若使用了 `-UseWorktree`，Codex 会在独立 worktree 分支产出修改；核验通过后由 Antigravity 汇总结果给用户决定合并，再将最终结论增量归档到 `{{MCP_NAME}}`。
