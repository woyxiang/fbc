# Markdown 输出模块 — 总体进度

> 项目：为 fbdoc 工具添加 GitHub Flavored Markdown (GFM) 输出格式支持。

## 进度总览

| 模块 | 任务文件 | 总任务数 | 已完成 | 状态 |
|------|---------|---------|--------|------|
| CWakka2md — Token→Markdown 转换器 | [tasks/CWakka2md.md](tasks/CWakka2md.md) | 14 (子任务 42) | 42 | 已完成 |
| CWiki2md — Markdown 输出编排器 | [tasks/CWiki2md.md](tasks/CWiki2md.md) | 6 (子任务 21) | 21 | 已完成 |
| fbdoc.bas — 主模块集成 | [tasks/fbdoc_bas.md](tasks/fbdoc_bas.md) | 3 (子任务 9) | 9 | 已完成 |
| Templates — 模板文件 | [tasks/templates.md](tasks/templates.md) | 2 (子任务 6) | 6 | 已完成 |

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
| 2026-05-20 | `-markdown` 产出验证通过——1068 页 Markdown 文件成功生成，DocToc.md 格式正确 |
| 2026-05-20 | 开始 `-markdown` 产出验证 |
| 2026-05-20 | fbdoc.bas 模块完成——集成编译零错误，fbdoc.exe 产出 1.44MB |
| 2026-05-20 | CWiki2md 模块完成——13/13 测试通过（重试 1 次后同步执行成功） |
| 2026-05-20 | CWiki2md 模块失败（第 1 次重试）——async runner 进程意外退出，无产出 |
| 2026-05-20 | CWakka2md 模块完成——44/44 测试通过，零错误零警告编译 |
| 2026-05-20 | Templates 模块完成——md_def.tpl.md 和 md_doctoc.tpl.md 创建完毕 |
| 2026-05-20 | Wave 1 启动——并行调度 Templates + CWakka2md 两个模块 |
| 2026-05-19 | 初始化任务分解，创建 4 个模块的任务清单 |
