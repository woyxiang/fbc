# Templates — Markdown 模板文件

> 模块职责：提供 Markdown 输出的页面外壳模板和 TOC 模板。

---

## T1：创建普通页面模板 `md_def.tpl.md`

- [x] **T1.1** 在 `manual/templates/default/code/` 下创建 `md_def.tpl.md` 文件
- [x] **T1.2** 模板内容：`# {$pg_title}` 标题行，后跟空行，再跟 `{$pg_body}` 正文占位符
- [x] **T1.3** 验证：不含任何 HTML 包装、YAML front matter、样式表或元数据（极简设计）

## T2：创建 TOC 目录页模板 `md_doctoc.tpl.md`

- [x] **T2.1** 在 `manual/templates/default/code/` 下创建 `md_doctoc.tpl.md` 文件
- [x] **T2.2** 模板内容：`# Table of Contents` 标题行，后跟空行，再跟 `{$toc_entries}` TOC 条目占位符
- [x] **T2.3** 确认 `{$toc_entries}` 是新模板变量名（与现有格式使用的 `{$pg_body}` 不同）

---

> **依赖**：无（独立于其他模块）
> **产出**：`manual/templates/default/code/md_def.tpl.md`、`manual/templates/default/code/md_doctoc.tpl.md`
