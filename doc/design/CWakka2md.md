# CWakka2md — Wakka → GFM Markdown 转换器

## 1. 模块职责

将 CWiki 解析后的 token 链表遍历，逐 token 转换为 GitHub Flavored Markdown (GFM) 文本。不修改 CWiki 解析器，仅消费已有 token 流。

## 2. 输入/输出

| 方向 | 类型 | 说明 |
|------|------|------|
| 输入 | `zstring ptr` (page name) | 当前页面名，用于链接生成 |
| 输入 | `CWiki ptr` | CWiki 实例，内含已解析的 token 链表 |
| 输出 | `string` | 完整 GFM Markdown 文本 |

## 3. 接口

```freebasic
namespace fb.fbdoc

  type CWakka2mdCtx as CWakka2mdCtx_

  type CWakka2md
    declare constructor()
    declare destructor()

    declare sub setIndentBase(byval value as integer)
    declare sub setTagDoGen(byval token_id as integer, byval value as integer)

    declare function gen(byval page as zstring ptr, byval wiki as CWiki ptr) as string

    ctx as CWakka2mdCtx ptr
  end type

end namespace
```

### 3.1 setIndentBase(value)

设置内容缩进基准值。KeyPg 类型页面设置为 `1`，其余为 `0`。影响 `{{fbdoc item="section"}}` 等块级元素的内边距逻辑。

### 3.2 setTagDoGen(token_id, value)

控制某类 token 是否生成输出。用于禁用 `WIKI_TOKEN_HORZLINE`、`WIKI_TOKEN_SECT_ITEM` 等。

### 3.3 gen(page, wiki)

遍历 wiki 的 token 链表，逐 token 调用内部转换函数，最后调用 `_closeTags()` 关闭所有未闭合的标签并返回结果字符串。

## 4. 内部上下文结构 (CWakka2mdCtx_)

```
type CWakka2mdCtx_
  page          as zstring ptr   '' 当前页面名
  indentbase    as integer       '' 缩进基准
  tagflags(0..WIKI_TAGS-1) as integer  '' 行内标签开关栈
  tagGenTb(0..WIKI_TOKENS-1) as integer '' 生成控制表
  nlcnt         as integer       '' 连续换行计数（用于段落检测）
  skipnl        as integer       '' 跳过后续换行标志
  newlevel      as integer       '' 待切换的列表层级
  level         as integer       '' 当前列表层级
  newindent     as integer       '' 待切换的缩进层级
  indent        as integer       '' 当前缩进层级
  noteLabel     as string        '' 提取的 NOTE 标签文本（"Note"/"Warning"等）
  boxLeftBuf    as string        '' BOXLEFT 列内容缓冲区
  boxRightBuf   as string        '' BOXRIGHT 列内容缓冲区
  inBoxLeft     as integer       '' 当前在 BOXLEFT 中
  inBoxRight    as integer       '' 当前在 BOXRIGHT 中
  inNote        as integer       '' 当前在 NOTES 中
  noteIsBlock   as integer       '' 当前 NOTES 是否为块级
  fbcode        as CFbCode ptr   '' （保留引用，但在 MD 中不做语法高亮）
end type
```

## 5. Token 转换详细映射

### 5.1 行内格式

| Token | 输出 (开/关) | 规则 |
|-------|-------------|------|
| `WIKI_TOKEN_BOLD` | `**` ←→ `**` | 奇数层开，偶数层关（TagFlag 自增，`and 1` 判奇偶） |
| `WIKI_TOKEN_ITALIC` | `*` ←→ `*` | 同上 |
| `WIKI_TOKEN_UNDERLINE` | `<u>` ←→ `</u>` | GFM 无原生下划线，回退 HTML |
| `WIKI_TOKEN_MONOSPACE` | `` ` `` ←→ `` ` `` | 单反引号行内代码 |
| `WIKI_TOKEN_STRIKE` | `~~` ←→ `~~` | GFM 删除线 |
| `WIKI_TOKEN_CENTER` | `<center>` ←→ `</center>` | HTML 回退 |
| `WIKI_TOKEN_KBD` | `<kbd>` ←→ `</kbd>` | HTML 回退 |
| `WIKI_TOKEN_BOLD_SECTION` | 同 BOLD | 无区别 |

### 5.2 NOTES（行内笔记）——上下文感知

**设计决定 (Q1=C)**：根据 NOTES 出现的位置采用不同格式。

**段落级（`noteIsBlock = TRUE`）**：
```
> **Note:** content
```

**行内（`noteIsBlock = FALSE`）**：
```
*Note:* content
```

**标签提取逻辑**：
当遇到 `WIKI_TOKEN_NOTES` 开 token 时，检查当前缓冲区尾部或最近 TEXT token 是否为 `!!Xxx` 格式。如果匹配正则 `^!!([A-Za-z]+)`，提取组 1 作为 label；默认 label = `"Note"`。

**段落检测算法**：
```
if nlcnt >= 1 or ctx->skipnl then
    noteIsBlock = TRUE
else
    noteIsBlock = FALSE
end if
```

NOTES 关闭时：
- 块级：后续添加空行分隔
- 行内：不添加额外空白

### 5.3 标题

| Token | 输出 |
|-------|------|
| `WIKI_TOKEN_HEADER` (level=3) | `### ` (打开)、空（关闭） |

层级由 `token->header->level` 决定：
- level=6 → `#`
- level=5 → `##`
- level=4 → `###`
- level=3 → `####`
- level=2 → `#####`

（Wakka 中等号数量对应标题层级，3 个等号 `=== H4 ===` 对应 MD 的 `####`）

HEADER 打开时在行首输出 `(7-level)` 个 `#` 后跟空格；HEADER 关闭时输出空行（段落分隔）。公式：`#` 个数 = `7 - level`。

### 5.4 链接

| 格式 | 输出 |
|------|------|
| `[[PageName]]` | `[PageName](PageName.md)` |
| `[[PageName\|Display]]` | `[Display](PageName.md)` |
| `[[PageName\|Display\|#anchor]]` | `[Display](PageName.md#anchor)` |
| 协议 URL（含 `:`） | 原样链接，不加 `.md` |

**KeyPg 页面**（`lcase(left(url,5)) = "keypg"`）：
显示文本使用 `FormatPageTitle()` 格式化。

**锚点处理**：
`WIKI_TOKEN_LINK` 的 link 结构体有 `pipechar` 字段标记 `|` 字符。当管道符后还有 `#anchor` 时，追加到 URL。

### 5.5 代码块

| Token | 条件 | 输出 |
|-------|------|------|
| `WIKI_TOKEN_CODE` | 有 lang | `` ```lang\n...\n``` `` |
| `WIKI_TOKEN_CODE` | 无 lang | `` ```\n...\n``` `` |
| `WIKI_TOKEN_PRE` | — | `` ```\n...\n``` `` |

- `token->code->lang` 提供语言标记（如 "freebasic"）
- 不做语法高亮（Q6：丢弃 CFbCode 高亮逻辑）
- 代码块前后各留一个空行

### 5.6 表格

| 输入 | 输出 |
|------|------|
| `WIKI_TOKEN_ACTION` (table) | GFM 表格 |
| `WIKI_TOKEN_BOXLEFT/BOXRIGHT` | 2 列 GFM 表格 (Q2=A) |

#### 5.6.1 {{table}} action

从 `paramsTb` 获取 `columns` 和 `cells` 参数，`cells` 以 `;` 分隔。

```
| Col1 | Col2 | Col3 |
|------|------|------|
| A    | B    | C    |
| D    | E    | F    |
```

- 第一行为表头
- 第二行为分隔行（`|---|...|`）
- 后续行按 `columns` 参数分行填充
- `###` 占位符 → 空单元格（`|` 左右留空或 `&nbsp;`？**留空**：`| |`）
- 单元格内文本原样输出（不做额外转义）

#### 5.6.2 BOXLEFT/BOXRIGHT（双栏布局）

在打开 BOXLEFT 时清空 `boxLeftBuf`，标记 `inBoxLeft = TRUE`。后续 token 渲染结果追加到 `boxLeftBuf`。

在 BOXRIGHT 打开时：标记切换到 `inBoxRight = TRUE`。后续追加到 `boxRightBuf`。

在 BOXRIGHT 关闭时：将两列缓冲合并为单行 2 列表格：

```
| (boxLeftBuf 去除首尾空行) | (boxRightBuf 去除首尾空行) |
```

注意：列内若含换行，需替换为 `<br>` 或使用 GFM 多行单元格（不原生支持）。**处理**：简单将列内换行替换为空格，保持单行。

### 5.7 列表

| Token | 输出 |
|-------|------|
| `WIKI_TOKEN_LIST` | `- item` (按 level 缩进 2 空格/级) |

```
- Item level 1
  - Item level 2
    - Item level 3
```

- `ctx->level` 跟踪当前列表嵌套
- 层级变化时先关闭旧层级（输出空行），再打开新层级
- 列表项前后不需要 HTML `<li>` 包裹

### 5.8 Action 处理

| Action | 处理 |
|--------|------|
| `fbdoc` | **全部忽略**，不产生任何输出 |
| `table` | GFM 表格（见 5.6.1） |
| `image` | `![alt](images/filename.ext)`（见 5.9） |
| `anchor` | 忽略/内部链接 |
| `color` / `colour` | 忽略标记，仅保留内部文本 |
| 其他未知 action | 忽略 |

对于 anchor action：如果参数含 `|`（如 `name="target|display"`），转为内部链接 `[display](#target)`；纯锚点忽略（GFM 自动为标题生成 id）。

### 5.9 图片

**设计决定 (Q5=B)**：始终生成 `![alt](images/filename.ext)`，不检查文件是否存在。

```
!(alt text](images/filename.png)
```

- `alt` 来自 action 的 `alt` 参数
- URL 只取基名：`"images/" + GetBaseName(url)`
- 不检查文件存在性

### 5.10 其他 Token

| Token | 输出 | 说明 |
|-------|------|------|
| `WIKI_TOKEN_FORCENL` (`---`) | 空行 `\n\n` | 段落分隔，不用 `<br>` |
| `WIKI_TOKEN_HORZLINE` (`----`) | `---` + 空行 | 水平线 |
| `WIKI_TOKEN_CLEAR` | 空行 `\n\n` | Q4=A |
| `WIKI_TOKEN_NEWLINE` | `\n` | 段落分隔由多连续换行产生 |
| `WIKI_TOKEN_INDENT` | 入栈/出栈 | 控制缩进层级，本身不输出文本 |
| `WIKI_TOKEN_LT` | `&lt;` | |
| `WIKI_TOKEN_GT` | `&gt;` | |
| `WIKI_TOKEN_RAW` | 原样输出 | Q3=A，GFM 允许 HTML 直通 |
| `WIKI_TOKEN_TEXT` | 原样输出 | 注意：MD 标记符不出现在 TEXT 中（已被 CWiki 分词消耗） |
| `WIKI_TOKEN_SECT_ITEM` | 忽略 | 由 setTagDoGen(false) 禁用 |

## 5. 关键算法

### 5.1 换行与段落管理

```
case WIKI_TOKEN_NEWLINE:
    nlcnt += 1
    if not skipnl:
        emit "\n"
    skipnl = FALSE
    newlevel = 0
    newindent = 0

case WIKI_TOKEN_HEADER / CODE / PRE / HORZLINE / TABLE:
    先 closeList() + flush 缩进
    emit 内容
    skipnl = TRUE   '' 跳过内容后的首个换行，避免多余空行
```

### 5.2 标签开关逻辑（TagFlag 栈）

每个行内标签维护 `tagFlags(tagId)` 计数器：
- 遇到开 token：`tagFlags += 1`；若 `and 1` → 输出开始标记
- 遇到关 token：输出结束标记；`tagFlags -= 1`

`_closeTags()` 在内容末尾强制关闭所有 `tagFlags and 1` 的标签。

### 5.3 列表层级切换

```
'' 如果要升层
while level < newlevel:
    level += 1
    emit "\n" + space(2*level)  '' 可选空行分隔

'' 如果要降层
while level > newlevel:
    level -= 1
    emit "\n"

'' 在降层后输出新的列表项
emit "- "
```

## 6. 依赖

- `CWiki.bi` — token 枚举、WikiToken 类型、CWiki 类
- `fbdoc_defs.bi` — 基础常量
- `fbdoc_string.bi` — ZSet、ZFree、ReplaceSubStr、GetBaseName
- `fbdoc_keywords.bi` — FormatPageTitle（仅用于链接显示文本）
- `CFbCode.bi` — （保留引用但不用于语法高亮，Q6）

## 7. 文件清单

- `libfbdoc/CWakka2md.bi` — 接口声明
- `libfbdoc/CWakka2md.bas` — 实现

## 8. 待确认/风险点

| # | 事项 | 状态 |
|---|------|------|
| 1 | NOTES 标签提取在 TEXT token 中匹配 `!!Xxx` 前缀，若 `!!` 后无字母则默认 "Note" | 已确认 |
| 2 | BOX 双栏转为单行 2 列表格，列内换行转空格 | 已确认 Q2=A |
| 3 | 不做文本转义——CWiki 已将所有 Markdown 特殊字符作为 token 消费 | 低风险 |
| 4 | 标题层级映射（Wakka `======` → MD `#`）与 CWiki header->level 的对应关系已在 CWiki 解析器中定义 | 需验证 |
