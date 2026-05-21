# CWakka2md — Token → GFM Markdown 转换器

> 模块职责：遍历 CWiki 解析后的 token 链表，逐 token 转换为 GitHub Flavored Markdown (GFM) 文本。

---

## T1：创建接口声明文件 `libfbdoc/CWakka2md.bi`

- [x] **T1.1** 定义 `CWakka2mdCtx_` 内部上下文结构体，包含字段：`page`, `indentbase`, `tagflags(0..WIKI_TAGS-1)`, `tagGenTb(0..WIKI_TOKENS-1)`, `nlcnt`, `skipnl`, `newlevel`, `level`, `newindent`, `indent`, `noteLabel`, `boxLeftBuf`, `boxRightBuf`, `inBoxLeft`, `inBoxRight`, `inNote`, `noteIsBlock`, `fbcode`
- [x] **T1.2** 声明 `CWakka2md` 类型（在 `namespace fb.fbdoc` 内），包含：`constructor()`, `destructor()`, `setIndentBase(byval value as integer)`, `setTagDoGen(byval token_id as integer, byval value as integer)`, `gen(byval page as zstring ptr, byval wiki as CWiki ptr) as string`, `ctx as CWakka2mdCtx ptr`
- [x] **T1.3** 引用必要的依赖头文件（`CWiki.bi`, `fbdoc_defs.bi`, `fbdoc_string.bi`, `CFbCode.bi` 等）

## T2：创建实现文件 `libfbdoc/CWakka2md.bas`—基础框架

- [x] **T2.1** 实现构造函数：分配 `CWakka2mdCtx_` 内存，初始化所有计数器为 0、布尔值为 FALSE；遍历 `tagGenTb` 全设为 TRUE
- [x] **T2.2** 实现析构函数：释放 ctx 内存
- [x] **T2.3** 实现 `setIndentBase(value)`：将 `ctx->indentbase` 赋值为 value
- [x] **T2.4** 实现 `setTagDoGen(token_id, value)`：将 `ctx->tagGenTb(token_id)` 赋值为 value

## T3：实现 `gen()` 主遍历循环框架

- [x] **T3.1** 实现 `gen()` 函数：打开 `CWikiConstIterator`，对每个 token 做 `select case token->id` 分发到对应 handler
- [x] **T3.2** 实现 `_closeTags()` 私有辅助函数：遍历 `tagFlags`，关闭所有 `(value and 1)` 的标签（输出对应结束标记）
- [x] **T3.3** 在 `gen()` 末尾调用 `_closeTags()` 并返回结果字符串
- [x] **T3.4** 实现 `_emit(s as string)` 或类似输出累计辅助（向内部 string buffer 追加内容）

## T4：行内格式 Token 处理

- [x] **T4.1** **BOLD** 开/关：TagFlag 计数器逻辑，输出 `**`
- [x] **T4.2** **ITALIC** 开/关：输出 `*`
- [x] **T4.3** **UNDERLINE** 开/关：输出 `<u>` / `</u>`
- [x] **T4.4** **MONOSPACE** 开/关：输出 `` ` ``
- [x] **T4.5** **STRIKE** 开/关：输出 `~~`
- [x] **T4.6** **CENTER** 开/关：输出 `<center>` / `</center>`
- [x] **T4.7** **KBD** 开/关：输出 `<kbd>` / `</kbd>`
- [x] **T4.8** **BOLD_SECTION**：复用 BOLD 处理逻辑

## T5：NOTES（行内笔记）—上下文感知处理

- [x] **T5.1** **NOTES 打开时**：检查 `!!Xxx` 正则提取 label
- [x] **T5.2** 实现段落检测：`nlcnt>=1 or skipnl` → `noteIsBlock=TRUE`
- [x] **T5.3** **NOTES 打开输出**：块级 → `> **Note:** `；行内 → `*Note:* `
- [x] **T5.4** **NOTES 关闭输出**：块级添加空行；行内无额外空白
- [x] **T5.5** 记录 NOTE 开/关状态（`ctx->inNote`）

## T6：标题 Token 处理

- [x] **T6.1** **HEADER 打开**：输出 `(7-level)` 个 `#` 后跟空格
- [x] **T6.2** **HEADER 关闭**：输出空行
- [x] **T6.3** 在 HEADER 处理前先调用 `_closeList()`

## T7：链接 Token 处理

- [x] **T7.1** 处理 `[[PageName]]`：输出 `[PageName](PageName.md)`
- [x] **T7.2** 处理 `[[PageName|Display]]`：输出 `[Display](PageName.md)`
- [x] **T7.3** 处理 `[[PageName|Display|#anchor]]`：输出 `[Display](PageName.md#anchor)`
- [x] **T7.4** 处理协议 URL：原样链接，不加 `.md` 后缀
- [x] **T7.5** 处理 KeyPg 页面：使用 `FormatPageTitle()` 格式化
- [x] **T7.6** 处理 `WIKI_TOKEN_LINK_URL`：输出 `[url](url)`

## T8：代码块 Token 处理

- [x] **T8.1** **CODE 有 lang**：输出 `` ```lang\n `` 开头和结尾
- [x] **T8.2** **CODE 无 lang**：输出 `` ``` `` 开头和结尾
- [x] **T8.3** **PRE**：等同 CODE 无 lang 处理
- [x] **T8.4** 代码块前后各留一个空行

## T9：表格 Token 处理

- [x] **T9.1** **{{table}} action**：生成 GFM 表格
- [x] **T9.2** `###` 占位符处理：转为空单元格
- [x] **T9.3** **BOXLEFT 打开**：清空 `boxLeftBuf`，标记 `inBoxLeft=TRUE`
- [x] **T9.4** **BOXRIGHT 切换**：标记 `inBoxRight=TRUE`
- [x] **T9.5** **BOXRIGHT 关闭**：合并双列为单行 2 列表格

## T10：列表 Token 处理

- [x] **T10.1** 实现列表层级跟踪（`ctx->level`）和缩进（每级 2 空格）
- [x] **T10.2** 实现层级切换算法
- [x] **T10.3** 处理 `newlevel` / `newindent` 延迟切换逻辑
- [x] **T10.4** 实现 `_closeList()` 辅助

## T11：图片 Token 处理

- [x] **T11.1** 处理 `{{image}} action`：输出 `![alt](images/basename.ext)`
- [x] **T11.2** 不检查文件是否存在

## T12：Action 分发处理

- [x] **T12.1** `fbdoc` action：完全忽略
- [x] **T12.2** `table` action：委托到 T9.1 表格处理
- [x] **T12.3** `image` action：委托到 T11.1 图片处理
- [x] **T12.4** `anchor` action：纯锚点忽略；若含 `|`→输出 `[display](#target)`
- [x] **T12.5** `color` / `colour` action：忽略标记
- [x] **T12.6** 未知 action：忽略

## T13：其他 Token 处理

- [x] **T13.1** **FORCENL**：输出 `\n\n`
- [x] **T13.2** **HORZLINE**：输出 `---` + 空行
- [x] **T13.3** **CLEAR**：输出 `\n\n`
- [x] **T13.4** **NEWLINE**：`nlcnt+=1`；输出 `\n`；重置状态
- [x] **T13.5** **INDENT** 开/关
- [x] **T13.6** **LT**：输出 `&lt;`
- [x] **T13.7** **GT**：输出 `&gt;`
- [x] **T13.8** **RAW**：原样输出
- [x] **T13.9** **TEXT**：原样输出
- [x] **T13.10** **SECT_ITEM**：由 tagGenTb 禁用则跳过

## T14：换行与段落管理算法

- [x] **T14.1** 实现 `skipnl` 机制
- [x] **T14.2** 实现 `nlcnt` 段落检测
- [x] **T14.3** 在块级 token 前后确保合适的空行间距

---

> **依赖**：`CWiki.bi`、`fbdoc_defs.bi`、`fbdoc_string.bi`、`fbdoc_keywords.bi`、`CFbCode.bi`
> **产出**：`libfbdoc/CWakka2md.bi`、`libfbdoc/CWakka2md.bas`
