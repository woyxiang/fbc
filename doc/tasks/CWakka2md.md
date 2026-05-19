# CWakka2md — Token → GFM Markdown 转换器

> 模块职责：遍历 CWiki 解析后的 token 链表，逐 token 转换为 GitHub Flavored Markdown (GFM) 文本。

---

## T1：创建接口声明文件 `libfbdoc/CWakka2md.bi`

- [ ] **T1.1** 定义 `CWakka2mdCtx_` 内部上下文结构体，包含字段：`page`, `indentbase`, `tagflags(0..WIKI_TAGS-1)`, `tagGenTb(0..WIKI_TOKENS-1)`, `nlcnt`, `skipnl`, `newlevel`, `level`, `newindent`, `indent`, `noteLabel`, `boxLeftBuf`, `boxRightBuf`, `inBoxLeft`, `inBoxRight`, `inNote`, `noteIsBlock`, `fbcode`
- [ ] **T1.2** 声明 `CWakka2md` 类型（在 `namespace fb.fbdoc` 内），包含：`constructor()`, `destructor()`, `setIndentBase(byval value as integer)`, `setTagDoGen(byval token_id as integer, byval value as integer)`, `gen(byval page as zstring ptr, byval wiki as CWiki ptr) as string`, `ctx as CWakka2mdCtx ptr`
- [ ] **T1.3** 引用必要的依赖头文件（`CWiki.bi`, `fbdoc_defs.bi`, `fbdoc_string.bi`, `CFbCode.bi` 等）

## T2：创建实现文件 `libfbdoc/CWakka2md.bas`—基础框架

- [ ] **T2.1** 实现构造函数：分配 `CWakka2mdCtx_` 内存，初始化所有计数器为 0、布尔值为 FALSE；遍历 `tagGenTb` 全设为 TRUE
- [ ] **T2.2** 实现析构函数：释放 ctx 内存
- [ ] **T2.3** 实现 `setIndentBase(value)`：将 `ctx->indentbase` 赋值为 value
- [ ] **T2.4** 实现 `setTagDoGen(token_id, value)`：将 `ctx->tagGenTb(token_id)` 赋值为 value

## T3：实现 `gen()` 主遍历循环框架

- [ ] **T3.1** 实现 `gen()` 函数：打开 `CWikiConstIterator`，对每个 token 做 `select case token->id` 分发到对应 handler
- [ ] **T3.2** 实现 `_closeTags()` 私有辅助函数：遍历 `tagFlags`，关闭所有 `(value and 1)` 的标签（输出对应结束标记）
- [ ] **T3.3** 在 `gen()` 末尾调用 `_closeTags()` 并返回结果字符串
- [ ] **T3.4** 实现 `_emit(s as string)` 或类似输出累计辅助（向内部 string buffer 追加内容）

## T4：行内格式 Token 处理

- [ ] **T4.1** **BOLD** 开/关：实现 TagFlag 计数器逻辑——开时 `tagFlags+=1`，若 `and 1` 为真输出 `**`；关时输出 `**`，`tagFlags-=1`
- [ ] **T4.2** **ITALIC** 开/关：同上机制，输出 `*`
- [ ] **T4.3** **UNDERLINE** 开/关：输出 `<u>` / `</u>`（GFM 无原生下划线）
- [ ] **T4.4** **MONOSPACE** 开/关：输出 `` ` `` / `` ` ``（单反引号行内代码）
- [ ] **T4.5** **STRIKE** 开/关：输出 `~~` / `~~`
- [ ] **T4.6** **CENTER** 开/关：输出 `<center>` / `</center>`
- [ ] **T4.7** **KBD** 开/关：输出 `<kbd>` / `</kbd>`
- [ ] **T4.8** **BOLD_SECTION**：复用 BOLD 处理逻辑

## T5：NOTES（行内笔记）—上下文感知处理

- [ ] **T5.1** **NOTES 打开时**：检查当前缓冲区尾部或最近 TEXT token 是否匹配 `!!Xxx` 正则；匹配则提取 group 1 作为 label，默认 `"Note"`；存入 `ctx->noteLabel`
- [ ] **T5.2** 实现段落检测：读取 `nlcnt` 和 `skipnl` 状态，若 `nlcnt>=1 or skipnl` → `noteIsBlock=TRUE`，否则 FALSE
- [ ] **T5.3** **NOTES 打开输出**：块级 → `> **Note:** ` 格式；行内 → `*Note:* ` 格式（含 label 前缀）
- [ ] **T5.4** **NOTES 关闭输出**：块级时后续添加空行分隔；行内不添加额外空白
- [ ] **T5.5** 记录 NOTE 开/关状态（`ctx->inNote`），防止嵌套中的错误行为

## T6：标题 Token 处理

- [ ] **T6.1** **HEADER 打开**：从 `token->header->level` 读取层级；在行首输出 `(7-level)` 个 `#` 后跟空格（如 level=3 → `#### `）
- [ ] **T6.2** **HEADER 关闭**：输出空行（段落分隔）
- [ ] **T6.3** 在 HEADER 处理前先调用 `_closeList()` 和 flush 缩进

## T7：链接 Token 处理

- [ ] **T7.1** 处理 `[[PageName]]`：输出 `[PageName](PageName.md)`
- [ ] **T7.2** 处理 `[[PageName|Display]]`：输出 `[Display](PageName.md)`
- [ ] **T7.3** 处理 `[[PageName|Display|#anchor]]`：输出 `[Display](PageName.md#anchor)`，利用 `token->link->pipechar` 字段
- [ ] **T7.4** 处理协议 URL（含 `:`）：原样链接，不加 `.md` 后缀
- [ ] **T7.5** 处理 KeyPg 页面（`lcase(left(url,5))="keypg"`）：显示文本使用 `FormatPageTitle()` 格式化
- [ ] **T7.6** 处理 `WIKI_TOKEN_LINK_URL`（直接 URL token）：原样输出为 `[url](url)`

## T8：代码块 Token 处理

- [ ] **T8.1** **CODE 有 lang**：输出 `` ```lang\n `` 开头，内容原样，`\n```\n` 结尾；读取 `token->code->lang`
- [ ] **T8.2** **CODE 无 lang**：输出 `` ```\n `` 开头，内容原样，`\n```\n` 结尾
- [ ] **T8.3** **PRE**：等同 CODE 无 lang 处理（`` ``` `` 围栏）
- [ ] **T8.4** 代码块前后各留一个空行；代码块内容不做语法高亮

## T9：表格 Token 处理

- [ ] **T9.1** **{{table}} action**：从 `paramsTb` 获取 `columns` 和 `cells` 参数；`cells` 以 `;` 分隔；第一行为表头（`| Col1 | Col2 |`），第二行为分隔行（`|------|------|`），后续按 columns 分行
- [ ] **T9.2** `###` 占位符处理：转为空单元格（`| |`）
- [ ] **T9.3** **BOXLEFT 打开**：清空 `boxLeftBuf`，标记 `inBoxLeft=TRUE`；后续渲染追加到 `boxLeftBuf`
- [ ] **T9.4** **BOXRIGHT 切换**：标记 `inBoxRight=TRUE`；后续追加到 `boxRightBuf`
- [ ] **T9.5** **BOXRIGHT 关闭**：合并双列为单行 2 列表格 `| leftBuf | rightBuf |`；列内换行替换为空格

## T10：列表 Token 处理

- [ ] **T10.1** 实现列表层级跟踪（`ctx->level`）和缩进（每级 2 空格）
- [ ] **T10.2** 实现层级切换算法：升层→输出空行+缩进；降层→输出空行；输出 `"- "` 列表项前缀
- [ ] **T10.3** 处理 `newlevel` / `newindent` 延迟切换逻辑（等下一个非 WHITESPACE token 时执行）
- [ ] **T10.4** 实现 `_closeList()` 辅助：输出空行重置 level 到 0

## T11：图片 Token 处理

- [ ] **T11.1** 处理 `{{image}}` action：从 `alt` 参数取替代文本，从 URL 取基名；输出 `![alt](images/basename.ext)`
- [ ] **T11.2** 不检查文件是否存在（Q5=B：始终生成 img 标签）

## T12：Action 分发处理

- [ ] **T12.1** `fbdoc` action：完全忽略，不产生任何输出（递归跳过子 token）
- [ ] **T12.2** `table` action：委托到 T9.1 表格处理
- [ ] **T12.3** `image` action：委托到 T11.1 图片处理
- [ ] **T12.4** `anchor` action：纯锚点忽略；若参数含 `|`→输出 `[display](#target)` 内部链接
- [ ] **T12.5** `color` / `colour` action：忽略标记，仅输出内部 token 内容
- [ ] **T12.6** 未知 action：忽略，仅输出内部 token 内容

## T13：其他 Token 处理

- [ ] **T13.1** **FORCENL** (`---`)：输出空行 `\n\n`（段落分隔，不用 `<br>`）
- [ ] **T13.2** **HORZLINE** (`----`)：输出 `---` + 空行（若 tagGenTb 启用）
- [ ] **T13.3** **CLEAR**：输出空行 `\n\n`
- [ ] **T13.4** **NEWLINE**：`nlcnt+=1`；若不 skipnl 则输出 `\n`；`skipnl=FALSE`；重置 `newlevel=0, newindent=0`
- [ ] **T13.5** **INDENT** 开/关：入栈/出栈缩进层级，本身不输出文本
- [ ] **T13.6** **LT**：输出 `&lt;`
- [ ] **T13.7** **GT**：输出 `&gt;`
- [ ] **T13.8** **RAW**：原样输出（GFM 允许 HTML 直通）
- [ ] **T13.9** **TEXT**：原样输出
- [ ] **T13.10** **SECT_ITEM**：由 tagGenTb 禁用则跳过，否则输出

## T14：换行与段落管理算法

- [ ] **T14.1** 实现 `skipnl` 机制：HEADER/CODE/PRE/HORZLINE/TABLE 处理后将 `skipnl=TRUE`，跳过紧随的 NEWLINE
- [ ] **T14.2** 实现 `nlcnt` 段落检测：多个连续 NEWLINE 代表段落分隔（用于 NOTES 的 block 判定）
- [ ] **T14.3** 在块级 token 前后确保合适的空行间距

---

> **依赖**：`CWiki.bi`、`fbdoc_defs.bi`、`fbdoc_string.bi`、`fbdoc_keywords.bi`、`CFbCode.bi`
> **产出**：`libfbdoc/CWakka2md.bi`、`libfbdoc/CWakka2md.bas`
