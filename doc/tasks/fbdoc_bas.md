# fbdoc.bas — 主模块 Markdown 集成

> 模块职责：在 `fbdoc.bas`（fbdoc 工具主入口）中添加 `-markdown` 格式支持。

---

## T1：新增 include 与枚举扩展

- [x] **T1.1** 在 include 区域（现有 `#include once "CWiki2txt.bi"` 之后）添加：`#include once "CWiki2md.bi"`
- [x] **T1.2** 在 `OUTPUT_FORMATS` 枚举中添加：`OUT_MARKDOWN = 16`（位掩码值 2^4）

## T2：添加命令行支持

- [x] **T2.1** 在帮助文本输出中（紧跟 `-texinfo` 行后）添加：`print "   -markdown      generate GitHub Flavored Markdown output"`
- [x] **T2.2** 在 CLI flag 解析的 `select case lcase(command(i))` 中添加：`case "-markdown", "-md"` → `bEmitFormats or= OUT_MARKDOWN`

## T3：添加 Emit 阶段 Markdown 输出块

- [x] **T3.1** 在 Emit 区 `OUT_TEXINFO` 块的 `end if` 之后，新增 `if ((bEmitFormats and OUT_MARKDOWN) <> 0) then ... end if` 块
- [x] **T3.2** 构建输出目录路径：`sOutputDir = sManualDir + "markdown/"`；模板目录：`sTemplateDir = sManualDir + "templates/default/code/"`
- [x] **T3.3** 创建目录：`hMkdir(sOutputDir)` + `hMkdir(sOutputDir + "images/")`
- [x] **T3.4** 清理并加载模板：`Templates.Clear()` → `Templates.LoadFile("md_def", ...)` → `Templates.LoadFile("md_doctoc", ...)`
- [x] **T3.5** 实例化 CWiki2md：`new CWiki2md(@"", 1, sOutputDir, paglist, toclist)` → 调用 `md->Emit()` → `delete md`

---

> **依赖**：`CWiki2md.bi`（T3 需要 CWiki2md 模块完成）
> **产出**：修改 `fbdoc/fbdoc.bas`
