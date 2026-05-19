# fbdoc.bas — 主模块 Markdown 集成

## 1. 模块职责

`fbdoc.bas` 是 fbdoc 工具的主入口。本文档描述为支持 `-markdown` 格式所需的所有修改。

## 2. 修改清单

### 2.1 新增 include（文件头部）

在现有 include 之后添加：

```freebasic
#include once "CWiki2md.bi"
```

当前 include 顺序参考：

```
#include once "CWiki2Chm.bi"
#include once "CWiki2fbhelp.bi"
#include once "CWiki2txt.bi"
#include once "CWiki2texinfo.bi"
#include once "CWiki2md.bi"        '' ← 新增
```

### 2.2 OUTPUT_FORMATS 枚举扩展

```freebasic
enum OUTPUT_FORMATS
    OUT_NONE     = 0
    OUT_CHM      = 1
    OUT_TXT      = 2
    OUT_FBHELP   = 4
    OUT_TEXINFO  = 8
    OUT_MARKDOWN = 16   '' ← 新增
end enum
```

按现有位掩码惯例，`OUT_MARKDOWN = 16`（2^4）。

### 2.3 Help 文本添加

在帮助输出的格式列表中添加：

```freebasic
print "   -markdown      generate GitHub Flavored Markdown output"
```

位置：紧跟 `-texinfo` 行的后面（保持字母/逻辑顺序）。

### 2.4 CLI Flag 解析

在 `select case lcase(command(i))` 中添加：

```freebasic
case "-markdown", "-md"
    bEmitFormats or= OUT_MARKDOWN
```

与现有格式 flag 的解析逻辑一致。

### 2.5 Emit 阶段——Markdown 输出块

在 `fbdoc.bas` 的 Emit 部分，在 `OUT_TEXINFO` 块之后（`end if` 之后），新增：

```freebasic
if( ( bEmitFormats and OUT_MARKDOWN ) <> 0 ) then

    '' Generate GFM Markdown output
    sOutputDir = sManualDir + "markdown/"
    sTemplateDir = sManualDir + "templates/default/code/"

    hMkdir( sOutputDir )

    '' Create images subdirectory
    hMkdir( sOutputDir + "images/" )

    Templates.Clear()
    Templates.LoadFile( "md_def", sTemplateDir + "md_def.tpl.md" )
    Templates.LoadFile( "md_doctoc", sTemplateDir + "md_doctoc.tpl.md" )

    dim as CWiki2md ptr md
    md = new CWiki2md( @"", 1, sOutputDir, paglist, toclist )
    md->Emit()
    delete md

end if
```

**设计说明**：

| 参数 | 值 | 理由 |
|------|-----|------|
| urlbase | `@""` | Markdown 使用本地相对路径链接，不需要 URL 前缀 |
| indentbase | `1` | 与 CHM/FBHELP 一致 |
| outputdir | `sManualDir + "markdown/"` | 需求指定的输出目录 |
| paglist | 全局 `paglist` | 所有输出格式共享的页面列表 |
| toclist | 全局 `toclist` | 共享的 TOC 列表 |
| lnklist | **不需要** | CWiki2md 构造函数签名不含 lnklist（参考 CWiki2fbhelp/CWiki2texinfo 模式） |

### 2.6 输出目录创建

在创建 `markdown/` 目录的同时，预创建 `markdown/images/` 子目录。图片复制由外部构建脚本处理（与 CHM 模式一致）。

## 3. 完整修改位置映射

| 修改项 | fbdoc.bas 行号范围（大致） | 说明 |
|--------|--------------------------|------|
| `#include "CWiki2md.bi"` | ~第 24 行 (include 区) | 头文件引用 |
| `OUT_MARKDOWN = 16` | ~第 55 行 (enum) | 枚举常量 |
| `-markdown` 帮助 | ~第 81 行 (help 区) | 帮助文本 |
| `-markdown` 解析 | ~第 120 行 (flag 区) | 命令行解析 |
| Emit 块 | ~第 213 行 (Emit 区末尾) | 输出逻辑 |

## 4. 与其他格式的共存

所有格式标志可以同时使用：

```
fbdoc -usecache -chm -markdown
```

这会在同一次运行中生成 HTML（`html/` 目录）和 Markdown（`markdown/` 目录）。`paglist` 和 `toclist` 被所有格式共享，`ResetEmitted()` 确保每个格式独立处理页面。

## 5. 依赖

| 依赖 | 说明 |
|------|------|
| `CWiki2md.bi` | Markdown 编排器接口 |
| 现有的 `Templates` 系统 | 模板加载 |
| 现有的 `hMkdir()` | 目录创建 |
| 现有的 `CPageList` | 页面/目录列表 |

## 6. 文件清单

- `fbdoc/fbdoc.bas` — 需要修改的文件（唯一）
