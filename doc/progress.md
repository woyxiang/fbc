# Markdown 输出模块 — 总体进度

> 项目：为 fbdoc 工具添加 GitHub Flavored Markdown (GFM) 输出格式支持。

## 进度总览

| 模块 | 任务文件 | 总任务数 | 已完成 | 状态 |
|------|---------|---------|--------|------|
| CWakka2md — Token→Markdown 转换器 | [tasks/CWakka2md.md](tasks/CWakka2md.md) | 14 (子任务 42) | 0 | 待开始 |
| CWiki2md — Markdown 输出编排器 | [tasks/CWiki2md.md](tasks/CWiki2md.md) | 6 (子任务 21) | 0 | 待开始 |
| fbdoc.bas — 主模块集成 | [tasks/fbdoc_bas.md](tasks/fbdoc_bas.md) | 3 (子任务 9) | 0 | 待开始 |
| Templates — 模板文件 | [tasks/templates.md](tasks/templates.md) | 2 (子任务 6) | 0 | 待开始 |

## 依赖关系

```
Templates (无依赖)
    └─→ fbdoc.bas (依赖 CWiki2md.bi)
            └─→ CWiki2md (依赖 CWakka2md.bi)
                    └─→ CWakka2md (依赖 CWiki.bi, fbdoc_*.bi)
```

## 执行顺序建议

1. **Templates** — 纯文本文件，可立即完成
2. **CWakka2md** — 核心转换器，完成后方可测试
3. **CWiki2md** — 编排器，依赖 CWakka2md
4. **fbdoc.bas** — 主模块集成，依赖 CWiki2md

## 更新日志

| 日期 | 更新内容 |
|------|---------|
| 2026-05-19 | 初始化任务分解，创建 4 个模块的任务清单 |
