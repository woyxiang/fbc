# fbdoc Markdown 输出功能需求文档

## 1. 概述

为 fbdoc 新增 **Markdown** 输出格式，使其能够将 FreeBASIC 手册（Wakka/Wikka wiki 格式）转换为 GitHub Flavored Markdown (GFM) 文件。

### 1.1 背景

fbdoc 是 FreeBASIC 用户手册的转换/生成工具。它从 Wakka wiki 源文件（`.wakka`）读取页面，通过 CWiki 解析器将 wiki 标记转换为 token 流，再由 CWakka2\* 转换器将 token 转换为目标格式，最后由 CWiki2\* 编排器负责页面加载、输出和目录生成。

当前支持的输出格式：

| 格式 | CLI Flag | 转换类 | 编排类 |
|------|----------|--------|--------|
| HTML (CHM) | `-chm` | CWakka2Html | CWiki2Chm |
| 纯文本 | `-txt` | CWakka2fbhelp (flat mode) | CWiki2txt |
| FBHELP | `-fbhelp` | CWakka2fbhelp | CWiki2fbhelp |
| Texinfo | `-texinfo` | CWakka2texinfo | CWiki2texinfo |

### 1.2 目标

新增 **GFM (GitHub Flavored Markdown)** 输出，方便将 FreeBASIC 手册发布于 GitHub、GitLab 等支持 Markdown 的平台，或作为静态站点生成器（如 MkDocs、Docusaurus 等）的输入。

---

## 2. 功能需求

### 2.1 CLI 接口

- 新增命令行 flag：**`-markdown`**（或简写 `-md`）
- 与其他格式 flag 可同时使用（如 `fbdoc -usecache -chm -markdown`）

在 `fbdoc.bas` 主模块中：
- 在 `OUTPUT_FORMATS` 枚举中添加 `OUT_MARKDOWN` 常量
- 解析命令行中 `-markdown` flag
- 在 help 输出中添加说明
- 在 Emit 阶段调用 CWiki2md

### 2.2 输出结构

**每页一个 `.md` 文件**，类似于 CHM/HTML 模式：

```
manual/markdown/
  ├── DocToc.md            (总目录页)
  ├── CatPgArray.md
  ├── KeyPgDim.md
  ├── KeyPgRedim.md
  ├── ...
  └── images/              (图片资源目录)
```

### 2.3 独立 TOC 文件

- 生成 `TOC.md` 作为独立目录页
- 目录条目使用 Markdown 链接，指向各页面文件：
  ```markdown
  - [Array Functions](CatPgArray.md)
  - [DIM](KeyPgDim.md)
  ```

### 2.4 模板系统

沿用现有模板机制：
- 模板文件放置于 `manual/templates/default/code/`，命名如 `md_def.tpl.md`
- 新增 `md_doctoc.tpl.md` 模板用于 TOC 页面结构
- 模板变量（`{$pg_title}`、`{$pg_body}` 等）沿用现有 Lang 扩展机制

---

## 3. Wakka → Markdown 转换映射

### 3.1 文本装饰

| Wakka 标记 | Markdown 输出 | 说明 |
|-------------|---------------|------|
| `**bold**` | `**bold**` | GFM 粗体 |
| `//italic//` | `*italic*` | GFM 斜体 |
| `__underline__` | `<u>underline</u>` | GFM 无原生下划线，使用 HTML |
| `##monospace##` | `` `monospace` `` | GFM 行内代码 |
| `--strike--` | `~~strike~~` | GFM 删除线 |
| `@@center@@` | `<center>text</center>` | GFM 无原生居中，使用 HTML |
| `??KBD??` | `<kbd>text</kbd>` | 键盘输入标记 |

### 3.2 标题

| Wakka 标记 | Markdown 输出 |
|-------------|---------------|
| `====== H1 ======` | `# H1` |
| `===== H2 =====` | `## H2` |
| `==== H3 ====` | `### H3` |
| `=== H4 ===` | `#### H4` |
| `== H5 ==` | `##### H5` |

### 3.3 链接

Wakka 内部链接格式 `[[PageName|DisplayText]]`（或 `[[PageName]]`）：

- 转换为 GFM 文件链接：
  ```markdown
  [DisplayText](PageName.md)
  ```
- 如果无 DisplayText（只有 PageName），则：
  ```markdown
  [PageName](PageName.md)
  ```
- 链接分类（如 `KeyPg*` 关键词页、`CatPg*` 分类页）保留原有逻辑

### 3.4 代码块

Wakka 中的代码块（`%%(freebasic)`）：

```markdown
​```freebasic
Dim x As Integer
​```
```

- 语言标记根据 `lang` 参数设置（`freebasic`、`qbasic` 等）
- 无语言标记的预格式化块（PRE）保持无语言标记：
  ```markdown
  ​```
  preformatted text
  ​```
  ```

### 3.5 表格

Wakka 的 `{{table ...}}` 动作：

```markdown
| Header 1 | Header 2 |
|----------|----------|
| Cell 1   | Cell 2   |
```

- 使用 GFM 表格语法（管道符分隔）
- 支持 `columns` 参数指定列数
- `cells` 参数中的单元格以 `;` 分隔

### 3.6 列表

Wakka 缩进列表（`\t` 或 `~` 前缀）：

```markdown
- Item 1
- Item 2
  - Nested item
```

- 使用 GFM 无序列表语法（`-` 开头）
- 嵌套层级通过缩进表示

### 3.7 其他元素

| Wakka | Markdown |
|-------|----------|
| 水平线 `----` | `---` |
| 换行 `\\` | 空行 |
| 图片 `{{image ...}}` | `![alt](images/...)`（相对路径） |
| 锚点 `{{anchor ...}}` | 忽略（Markdown 自动生成标题锚点） |

### 3.8 `{{fbdoc ...}}` 特殊标记

**全部忽略**。这些是 fbdoc 内部元数据标记，在 Markdown 输出中不产生可见内容。包括但不限于：

- `{{fbdoc item="title" ...}}`
- `{{fbdoc item="syntax" ...}}`
- `{{fbdoc item="section" ...}}`
- `{{fbdoc item="keyword" ...}}`
- `{{fbdoc item="filename" ...}}`
- `{{fbdoc item="back" ...}}`
- `{{fbdoc item="close" ...}}`

### 3.9 元数据

- **不需要 YAML front matter**（如 `---\ntitle: ...\n---`）
- 页面标题通过一级标题（`# Title`）自然呈现

### 3.10 图片

- 图片使用**相对路径**引用：`![alt](images/filename.png)`
- 图片文件需要被复制到输出目录的 `images/` 子目录中

---

## 4. 实现架构

### 4.1 新增文件

遵循现有架构模式，新增以下源文件：

```
libfbdoc/
  CWakka2md.bas              # Wakka→Markdown token 转换器
  CWakka2md.bi               # 头文件
  CWiki2md.bas               # Markdown 输出编排器
  CWiki2md.bi                # 头文件
```

模板文件：

```
manual/templates/default/code/
  md_def.tpl.md              # 页面外壳模板
  md_doctoc.tpl.md           # TOC 页面模板
```

### 4.2 CWakka2md 类接口

```freebasic
namespace fb.fbdoc

  type CWakka2md
    declare constructor()
    declare destructor()

    declare sub setIndentBase(byval value as integer)
    declare sub setTagDoGen(byval token_id as integer, byval value as integer)
    declare function gen(byval page as zstring ptr, byval wiki as CWiki ptr) as string
  end type

end namespace
```

职责：
- 遍历 CWiki 解析后的 token 链表
- 将每个 token 转换为对应的 GFM Markdown 文本
- 管理上下文状态（加粗/斜体等嵌套标记栈）

### 4.3 CWiki2md 类接口

```freebasic
namespace fb.fbdoc

  type CWiki2md
    declare constructor(byval urlbase as zstring ptr, byval indentbase as integer, _
                        byval outputdir as zstring ptr, byval paglist as CPageList ptr, _
                        byval toclist as CPageList ptr, byval lnklist as CPageList ptr)
    declare destructor()

    declare function EmitPages() as integer
    declare function EmitDefPage(byval page as CPage ptr, byval sbody as zstring ptr) as integer
    declare function Emit() as integer
    declare function EmitToc(byval sTocName as zstring ptr) as integer
  end type

end namespace
```

职责：
- 遍历页面列表，加载每个页面
- 调用 CWakka2md::gen() 转换页面内容
- 将模板变量替换并写入 `.md` 文件
- 生成 TOC 目录

### 4.4 fbdoc.bas 修改点

1. 添加 `#include once "CWiki2md.bi"`
2. `OUTPUT_FORMATS` 枚举添加 `OUT_MARKDOWN`
3. help 文本添加 `-markdown` 说明
4. 新增 `-markdown` flag 解析
5. 在 Emit 阶段添加 CWiki2md 的初始化和调用
6. 创建输出目录 `markdown/`

---

## 5. Token 转换详细映射

基于 CWiki.bi 中定义的 `WIKI_TOKEN` 枚举：

| WIKI_TOKEN | GFM Markdown 输出 |
|------------|-------------------|
| WIKI_TOKEN_BOLD | `**text**` |
| WIKI_TOKEN_ITALIC | `*text*` |
| WIKI_TOKEN_UNDERLINE | `<u>text</u>` |
| WIKI_TOKEN_MONOSPACE | `` `text` `` |
| WIKI_TOKEN_NOTES | `> **Note:**` 格式的 blockquote（如 Wakka 中有自定义标签则使用该标签） |
| WIKI_TOKEN_STRIKE | `~~text~~` |
| WIKI_TOKEN_CENTER | `<center>text</center>` |
| WIKI_TOKEN_HEADER | `# ` / `## ` 等按层级 |
| WIKI_TOKEN_CODE | ` ```lang\ntext\n``` ` |
| WIKI_TOKEN_PRE | ` ```\ntext\n``` ` |
| WIKI_TOKEN_LINK | `[text](url.md)` |
| WIKI_TOKEN_ACTION | 根据 action 类型分发处理 |
| WIKI_TOKEN_LIST | `- item` |
| WIKI_TOKEN_TEXT | 原样输出文本 |
| WIKI_TOKEN_INDENT | 缩进（嵌套列表） |
| WIKI_TOKEN_FORCENL | 空行（段落分隔），**不**使用 `<br>` HTML 标签 |
| WIKI_TOKEN_HORZLINE | `---` |
| WIKI_TOKEN_NEWLINE | 空行 |
| WIKI_TOKEN_BOXLEFT/B RIGHT | 忽略或 blockquote |
| WIKI_TOKEN_CLEAR | 忽略 |
| WIKI_TOKEN_KBD | `<kbd>text</kbd>` |
| WIKI_TOKEN_LT/GT | `&lt;` / `&gt;` |
| WIKI_TOKEN_SECT_ITEM | 忽略（显示由其他逻辑控制） |
| WIKI_TOKEN_RAW | HTML 直通或忽略 |
| WIKI_TOKEN_BOLD_SECTION | 粗体段落（`**text**`） |

---

## 6. Action 处理

Wakka 的 `{{action ...}}` 语法在 CWiki 中被解析为 `WIKI_TOKEN_ACTION` token，内含 `action->name` 和 `action->params`。

### 6.1 fbdoc action

全部忽略，不产生输出。

### 6.2 table action

转换为 GFM 表格：

```markdown
| Col1 | Col2 | Col3 |
|------|------|------|
| A    | B    | C    |
| D    | E    | F    |
```

- 第一行为表头（列数由 `columns` 参数决定）
- 第二行为分隔行 `|---|---|`
- 后续行按 `cells` 参数内容以 `;` 分隔填入
- `###` 占位符转换为空单元格

### 6.3 image action

转换为 GFM 图片：

```markdown
![alt text](images/filename.ext)
```

- 图片文件复制到 `output/markdown/images/` 目录
- 路径使用相对路径 `images/filename.ext`

### 6.4 anchor action

忽略。Markdown 标题天然具有锚点能力（GFM 自动为标题生成 id）。

### 6.5 color/colour action

**忽略**颜色标记。GFM 无原生颜色支持，且该标记主要用于内部样式而非语义，不产生任何样式输出，仅保留内部文本。

---

## 7. 文件命名与链接

### 7.1 输出文件命名

每个页面输出为 `{PageName}.md`，与页面名称一致：

```
KeyPgDim.wakka  →  KeyPgDim.md
CatPgArray.wakka → CatPgArray.md
```

### 7.2 内部链接转换

| 源格式 | 目标格式 |
|--------|----------|
| `[[KeyPgDim\|DIM]]` | `[DIM](KeyPgDim.md)` |
| `[[KeyPgRedim]]` | `[KeyPgRedim](KeyPgRedim.md)` |
| `[[KeyPgDim\|DIM\|#anchor]]` | `[DIM](KeyPgDim.md#anchor)` |

### 7.3 锚点

- 如果链接包含 `#anchor` 片段，保留在 Markdown 链接中
- Markdown 标题的锚点 ID 遵循 GFM 约定（小写、空格转连字符、移除特殊字符）

---

## 8. 模板设计

### 8.1 页面模板 (md_def.tpl.md)

```markdown
# {$pg_title}

{$pg_body}
```

不需要额外的 HTML 包装、样式表链接或元数据头。

### 8.2 TOC 模板 (md_doctoc.tpl.md)

```markdown
# Table of Contents

{$toc_entries}
```

---

## 9. 约束与假设

1. **FreeBASIC 语言**：所有新增代码使用 FreeBASIC 编写，遵循项目现有的编码风格（GPL v2 许可证）
2. **向后兼容**：不影响现有输出格式（CHM、TXT、FBHELP、TEXINFO）
3. **PCRE 依赖**：Markdown 输出不需要额外的正则处理，可完全通过 token 遍历实现
4. **不需要前端元数据 (YAML front matter)**：标题直接使用 `#` 一级标题
5. **图片从缓存/源位置复制**：参照 CHM 模式处理图片复制
6. **GFM 扩展语法**：使用 GFM 表格、任务列表等扩展语法，不使用纯 CommonMark
7. **兼容现有 CWiki 解析器**：不修改 CWiki 解析器，仅通过遍历已有 token 流生成 Markdown
8. **输出目录**：`manual/markdown/`（或由配置决定）

---

## 10. 测试计划

### 10.1 基本功能测试

- 使用本地缓存运行 `fbdoc -usecache -markdown`，验证所有页面生成 `.md` 文件
- 检查 TOC.md 中的链接正确指向各页面

### 10.2 格式测试

对每种 Wakka 标记验证 Markdown 输出正确性：
- 文本装饰（粗体、斜体、删除线、等宽等）
- 标题层级
- 代码块（有/无语言标记）
- 表格转换
- 内部链接
- 列表嵌套
- 图片引用
- 段落分隔

### 10.3 回归测试

- 确保 `-chm`、`-txt`、`-fbhelp`、`-texinfo` 输出不受影响

---

## 11. 已确认的设计决定

以下事项已经确认：

| # | 事项 | 决定 |
|---|------|------|
| 1 | GFM 兼容性 | 以 **GitHub** 为主要目标平台，后续可扩展 GitLab 等其他平台 |
| 2 | NOTE 提示块样式 | 使用 `> **Note:**` 格式的 blockquote；若 Wakka 源中有自定义标签名（如 `!!Warning`），则使用该标签，否则默认 `Note` |
| 3 | `{{color ...}}` 动作 | **忽略**颜色标记，仅保留内部文本内容 |
| 4 | `\\` 强制换行 | 转为**段落分隔**（空行），不使用 `<br>` HTML 标签 |

---

*文档版本：0.1*
*创建日期：2026-05-19*
*作者：待定*
