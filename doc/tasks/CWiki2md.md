# CWiki2md — Markdown 输出编排器

> 模块职责：Markdown 格式的顶层编排器。创建 CWakka2md 转换器，遍历页面列表，生成 .md 文件和 DocToc.md。

---

## T1：创建接口声明文件 `libfbdoc/CWiki2md.bi`

- [x] **T1.1** 定义 `CWiki2mdCtx_` 内部上下文结构体，包含字段：`urlbase`, `indentbase`, `outputdir`, `paglist`, `toclist`, `converter as CWakka2md ptr`, `wiki as CWiki ptr`
- [x] **T1.2** 声明 `CWiki2md` 类型（`namespace fb.fbdoc`），包含：`constructor(urlbase, indentbase, outputdir, paglist, toclist)`, `destructor()`, `EmitPages() as integer`, `EmitDefPage(page, sbody) as integer`, `Emit() as integer`, `EmitToc(sTocName) as integer`, `ctx as CWiki2mdCtx ptr`
- [x] **T1.3** 引用依赖头文件（`CWakka2md.bi`, `CWiki.bi`, `CPage.bi`, `CPageList.bi`, `fbdoc_loader.bi`, `fbdoc_templates.bi`, `fbdoc_keywords.bi`, `fbdoc_string.bi`, `fbdoc_lang.bi`）

## T2：实现构造函数与析构函数

- [x] **T2.1** 实现构造函数：分配 ctx 内存；保存所有参数到 ctx 对应字段；初始化 `converter` 和 `wiki` 为 NULL
- [x] **T2.2** 实现析构函数：若 `wiki` 非空则 delete；释放 ctx 内存

## T3：实现 `Emit()` 完整输出流程

- [x] **T3.1** 创建 CWakka2md 实例并存入 `ctx->converter`
- [x] **T3.2** 配置转换器：`setTagDoGen(WIKI_TOKEN_HORZLINE, FALSE)` + `setTagDoGen(WIKI_TOKEN_SECT_ITEM, FALSE)`
- [x] **T3.3** 创建 CWiki 实例并存入 `ctx->wiki`
- [x] **T3.4** 调用 `EmitPages()` 输出所有页面
- [x] **T3.5** 调用 `EmitToc(@"DocToc.md")` 输出 TOC 页
- [x] **T3.6** 销毁 `ctx->converter`、`ctx->wiki`；返回成功/失败计数

## T4：实现 `EmitPages()` — 遍历页面列表

- [x] **T4.1** 遍历 `ctx->paglist`；对每个 page 先检查 `page->GetEmitted()` 状态，已 emit 则跳过
- [x] **T4.2** 调用 `LoadPage(page->GetName(), TRUE)` 加载页面正文；若返回空则 `printlog` 错误并计数，跳过；若成功则调用 `EmitDefPage(page, body)`
- [x] **T4.3** 成功后调用 `page->SetEmitted(TRUE)`
- [x] **T4.4** 输出成功/失败计数日志

## T5：实现 `EmitDefPage()` — 单页解析+转换+模板+写入

- [x] **T5.1** 根据 page 名称前缀设置 `indentBase`：`KeyPg*`→1 且标题用 `FormatPageTitle()`；`ProPg*`→1 标题原样；其他→0 标题原样
- [x] **T5.2** 调用 `ctx->wiki->Parse(pageName, sbody)` 解析 Wiki 源码为 token 链表
- [x] **T5.3** 调用 `ctx->converter->gen(pageName, ctx->wiki)` 将 token 转为 Markdown 字符串
- [x] **T5.4** 选择模板：`pageName="DocToc"` → `Templates.Get("md_doctoc")`；其他 → `Templates.Get("md_def")`
- [x] **T5.5** 模板变量替换：`ReplaceSubStr(sHtml, "{$pg_body}", sBodyMd)`；`ReplaceSubStr(sHtml, "{$pg_title}", pageTitle)`
- [x] **T5.6** 调用 `Lang.ExpandString(sHtml)` 展开 `{#fb_*}` 语言变量
- [x] **T5.7** 写入输出文件：`ctx->outputdir + pageName + ".md"`；失败则静默跳过

## T6：实现 `EmitToc()` — 生成 DocToc.md

- [x] **T6.1** 遍历 `ctx->toclist`，按 `level` 嵌套构建 Markdown 无序列表（每级 2 空格缩进）
- [x] **T6.2** 每项格式：`- [PageTitle](PageName.md)`；使用 `page->GetFormattedTitle()` 获取显示标题
- [x] **T6.3** 加载 `md_doctoc` 模板，将 `{$toc_entries}` 替换为构建的列表
- [x] **T6.4** 处理边界：`toclist` 为空则跳过（不输出文件）
- [x] **T6.5** 写入输出文件：`ctx->outputdir + sTocName`

---

> **依赖**：`CWakka2md.bi`、`CWiki.bi`、`fbdoc_loader.bi`、`fbdoc_templates.bi`、`fbdoc_keywords.bi`、`fbdoc_string.bi`、`fbdoc_lang.bi`、`CPage.bi`、`CPageList.bi`
> **产出**：`libfbdoc/CWiki2md.bi`、`libfbdoc/CWiki2md.bas`
