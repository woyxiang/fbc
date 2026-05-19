# Templates — Markdown 模板文件

## 1. 模块职责

定义 Markdown 输出的页面外壳模板和 TOC 模板。沿用现有的 `Templates` 全局模板系统（基于 `COptions` 键值存储）。

## 2. 模板文件清单

| 文件 | 模板键名 | 用途 |
|------|---------|------|
| `manual/templates/default/code/md_def.tpl.md` | `md_def` | 普通页面外壳 |
| `manual/templates/default/code/md_doctoc.tpl.md` | `md_doctoc` | TOC 目录页外壳 |

## 3. 模板内容设计

### 3.1 md_def.tpl.md — 普通页面模板

```markdown
# {$pg_title}

{$pg_body}
```

**设计要点**：
- **不需要 YAML front matter**（需求 3.9 明确排除）
- **不需要 HTML 包装**、样式表链接或元数据头
- `{$pg_title}` — 页面标题，由 CWiki2md 替换
- `{$pg_body}` — 转换后的 Markdown 正文，由 CWiki2md 替换
- 模板变量使用现有 `ReplaceSubStr()` 机制替换，替换后再经 `Lang.ExpandString()` 处理以支持 `{#fb_...}` 语言变量

### 3.2 md_doctoc.tpl.md — TOC 模板

```markdown
# Table of Contents

{$toc_entries}
```

**变量**：
- `{$toc_entries}` — TOC 条目列表（由 CWiki2md::EmitToc() 动态构建）
- 注意：这与现有格式使用 `{$pg_body}` 不同；是一个新的模板变量名

## 4. 模板加载

在 `fbdoc.bas` 的 Emit 阶段（与 CHM/FBHELP 等并行）：

```freebasic
Templates.Clear()
Templates.LoadFile("md_def", sTemplateDir + "md_def.tpl.md")
Templates.LoadFile("md_doctoc", sTemplateDir + "md_doctoc.tpl.md")
```

模板目录路径：`sManualDir + "templates/default/code/"`

## 5. 变量替换流程

以 `EmitDefPage` 为例：

```
1. sHtml = Templates.Get("md_def")
2. sHtml = ReplaceSubStr(sHtml, "{$pg_body}", sBodyMd)   '' 替换正文
3. sHtml = ReplaceSubStr(sHtml, "{$pg_title}", sPageTitle) '' 替换标题
4. sHtml = Lang.ExpandString(sHtml)                        '' 展开 {#fb_*} 语言变量
5. 写入文件
```

## 6. 与其他模板格式对比

| 格式 | 模板键 | 包装层级 |
|------|--------|---------|
| CHM | `chm_def` | HTML + head + body + div 嵌套 |
| Texinfo | `texinfo_def` | `@node` + `@subsection` |
| FBHELP | (无独立页面模板) | 内联生成 |
| **Markdown** | `md_def` | **极简**：只有 `# Title` + body |

## 7. 扩展性

未来如需要：
- 可添加 `md_def.tpl.md` 的页脚信息（如编译日期、Wiki 链接）
- 可通过 `Lang.ExpandString()` 使用现有语言变量（如 `{#fb_docinfo_date}`）
- 可在 `{$pg_body}` 前后添加额外的 Markdown 格式内容

## 8. 文件清单

- `manual/templates/default/code/md_def.tpl.md`
- `manual/templates/default/code/md_doctoc.tpl.md`
