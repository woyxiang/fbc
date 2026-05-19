# CWiki2md — Markdown 输出编排器

## 1. 模块职责

Markdown 格式的顶层编排器。负责：
- 创建和配置 CWakka2md 转换器
- 遍历页面列表，加载、转换、输出每个页面为独立的 `.md` 文件
- 生成 `DocToc.md` 目录页
- 管理输出目录和模板

## 2. 输入/输出

| 方向 | 类型 | 说明 |
|------|------|------|
| 输入 | `zstring ptr` urlbase | 链接前缀（MD 模式为空，本地文件相对路径） |
| 输入 | `integer` indentbase | 缩进基准（1 = 关键字页面） |
| 输入 | `zstring ptr` outputdir | 输出目录（如 `manual/markdown/`） |
| 输入 | `CPageList ptr` paglist | 全部页面列表 |
| 输入 | `CPageList ptr` toclist | 目录结构页面列表 |
| 输出 | 多个 `.md` 文件 | 每页一个 Markdown 文件 |
| 输出 | `DocToc.md` | 总目录页 |

## 3. 接口

```freebasic
namespace fb.fbdoc

  type CWiki2mdCtx as CWiki2mdCtx_

  type CWiki2md
    declare constructor( _
        byval urlbase as zstring ptr, _
        byval indentbase as integer, _
        byval outputdir as zstring ptr, _
        byval paglist as CPageList ptr, _
        byval toclist as CPageList ptr)

    declare destructor()

    declare function EmitPages() as integer
    declare function EmitDefPage(byval page as CPage ptr, byval sbody as zstring ptr) as integer
    declare function Emit() as integer
    declare function EmitToc(byval sTocName as zstring ptr) as integer

    ctx as CWiki2mdCtx ptr
  end type

end namespace
```

### 3.1 构造函数参数

| 参数 | MD 模式下的值 |
|------|--------------|
| urlbase | `@""` （空，Markdown 使用本地相对链接） |
| indentbase | `1` |
| outputdir | `sManualDir + "markdown/"` |
| paglist | 全局页面列表 |
| toclist | 全局 TOC 列表 |

### 3.2 Emit()

完整的输出流程入口：

1. 创建 CWakka2md 实例
2. 配置转换器：
   ```
   converter->setTagDoGen(WIKI_TOKEN_HORZLINE, FALSE)
   converter->setTagDoGen(WIKI_TOKEN_SECT_ITEM, FALSE)
   ```
3. 调用 `EmitPages()` 输出所有页面
4. 调用 `EmitToc(@"DocToc.md")` 输出 TOC 页
5. 销毁转换器

返回 TRUE/FALSE。

### 3.3 EmitPages()

遍历 `paglist`：

```
for each page in paglist:
    if not page->GetEmitted():
        body = LoadPage(page->GetName(), TRUE)
        if body non-empty:
            EmitDefPage(page, body)
            page->SetEmitted(TRUE)
        else:
            log error, skip
```

输出成功/失败计数日志。

### 3.4 EmitDefPage(page, sbody)

单页处理：

1. 根据页面名前缀设置 indentBase：
   - `KeyPg*` → `indentBase = 1`，标题用 `FormatPageTitle()`
   - `ProPg*` → `indentBase = 1`，标题原样
   - 其他 → `indentBase = 0`，标题原样

2. 调用 CWiki 解析：`ctx->wiki->Parse(pageName, sbody)`

3. 调用转换器：`sBodyMd = ctx->converter->gen(pageName, ctx->wiki)`

4. 模板选择：
   - 页面名为 "DocToc" → `Templates.Get("md_doctoc")`
   - 其他 → `Templates.Get("md_def")`

5. 模板变量替换：
   ```
   sHtml = ReplaceSubStr(sHtml, "{$pg_body}", sBodyMd)
   sHtml = ReplaceSubStr(sHtml, "{$pg_title}", pageTitle)
   sHtml = Lang.ExpandString(sHtml)
   ```

6. 写入文件：`outputdir + pageName + ".md"`

### 3.5 EmitToc(sTocName)

生成 `DocToc.md`：

1. 遍历 `toclist`，按 level 嵌套构建 Markdown 列表：

   ```
   - [Page Title](PageName.md)
     - [Child Title](ChildPageName.md)
   ```

2. 使用 `page->GetFormattedTitle()` 作为链接显示文本

3. 嵌套通过缩进（每级 2 空格）

4. 加载 `md_doctoc` 模板，替换 `{$toc_entries}`，写入输出文件

## 4. 内部上下文 (CWiki2mdCtx_)

```
type CWiki2mdCtx_
    urlbase    as zstring ptr      '' 链接前缀（MD 为空）
    indentbase as integer          '' 缩进基准
    outputdir  as zstring ptr      '' 输出目录（结尾含 /）
    paglist    as CPageList ptr    '' 全部页面
    toclist    as CPageList ptr    '' TOC 页面
    converter  as CWakka2md ptr    '' 转换器实例（在 Emit 中创建）
    wiki       as CWiki ptr        '' Wiki 解析器实例
end type
```

## 5. 文件输出格式

### 5.1 普通页面 (KeyPgDim.md)

```markdown
# DIM

... Markdown body ...
```

### 5.2 TOC 页面 (DocToc.md)

```markdown
# Table of Contents

- [Array Functions](CatPgArray.md)
  - [DIM](KeyPgDim.md)
  - [REDIM](KeyPgRedim.md)
- [String Functions](CatPgString.md)
  - [ASC](KeyPgAsc.md)
  - ...
```

## 6. 输出目录结构

```
manual/markdown/
  ├── DocToc.md
  ├── CatPgArray.md
  ├── KeyPgDim.md
  ├── KeyPgRedim.md
  ├── ...
  └── images/              '' 图片由外部构建步骤复制
```

## 7. 依赖

| 依赖 | 用途 |
|------|------|
| `CWiki.bi` | 页面解析 |
| `CWakka2md.bi` | Token→Markdown 转换 |
| `fbdoc_loader.bi` | LoadPage() |
| `fbdoc_templates.bi` | Templates.Get() 模板加载 |
| `fbdoc_keywords.bi` | FormatPageTitle() |
| `fbdoc_string.bi` | ReplaceSubStr() |
| `fbdoc_lang.bi` | Lang.ExpandString() |
| `CPage.bi` / `CPageList.bi` | 页面/列表数据结构 |
| `printlog.bi` | 日志输出 |

## 8. 错误处理

| 场景 | 处理 |
|------|------|
| 页面加载失败 (LoadPage 返回空) | `printlog` 输出错误并计数，跳过该页 |
| 转换器为 NULL | 跳过该页 |
| 输出文件无法创建 | `_OutputFile` 返回 FALSE；静默跳过（与其他格式一致） |
| TOC list 为空 | 跳过 EmitToc |

## 9. 文件清单

- `libfbdoc/CWiki2md.bi` — 接口声明
- `libfbdoc/CWiki2md.bas` — 实现
