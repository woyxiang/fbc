'' CWiki2md_test - unit tests for CWiki2md module
''

#include once "fbdoc_defs.bi"
#include once "CWiki.bi"
#include once "CWakka2md.bi"
#include once "CPage.bi"
#include once "CPageList.bi"
#include once "fbdoc_templates.bi"
#include once "fbdoc_string.bi"
#include once "fbdoc_lang.bi"

'' Include implementation to access CWiki2mdCtx_ internals for testing
#include once "CWiki2md.bas"

using fb.fbdoc

'' Test assertion macros
#macro CHECK(condition, message)
	if not (condition) then
		print "FAIL: " + message
		end 1
	end if
#endmacro

#macro CHECK_EQUAL(actual, expected, message)
	if (actual) <> (expected) then
		print "FAIL: " + message
		print "  expected: [" + (expected) + "]"
		print "  actual:   [" + (actual) + "]"
		end 1
	end if
#endmacro

#macro CHECK_CONTAINS(haystack, needle, message)
	if instr((haystack), (needle)) = 0 then
		print "FAIL: " + message
		print "  needle:   [" + (needle) + "]"
		print "  haystack: [" + (haystack) + "]"
		end 1
	end if
#endmacro

#macro CHECK_NOTCONTAINS(haystack, needle, message)
	if instr((haystack), (needle)) > 0 then
		print "FAIL: " + message
		print "  found:    [" + (needle) + "]"
		print "  haystack: [" + (haystack) + "]"
		end 1
	end if
#endmacro

dim as string sTestDir = "test_output_md/"
if mkdir(sTestDir) then
end if

'' Load templates for testing
Templates.Clear()
Templates.LoadFile("md_def", "../manual/templates/default/code/md_def.tpl.md")
Templates.LoadFile("md_doctoc", "../manual/templates/default/code/md_doctoc.tpl.md")

'' =====================================================================
'' Test 1: Constructor / Destructor
'' =====================================================================

dim as CWiki2md ptr md
dim as CPageList ptr paglist, toclist

paglist = new CPageList
toclist = new CPageList

md = new CWiki2md(@"", 1, sTestDir, paglist, toclist)
CHECK(md <> NULL, "T1.1: Constructor should return non-NULL")
CHECK(md->ctx <> NULL, "T1.2: ctx should be non-NULL after construction")
CHECK(md->ctx->paglist = paglist, "T1.3: paglist should be stored")
CHECK(md->ctx->toclist = toclist, "T1.4: toclist should be stored")
CHECK(md->ctx->converter = NULL, "T1.5: converter should be NULL initially")
CHECK(md->ctx->wiki = NULL, "T1.6: wiki should be NULL initially")
CHECK(md->ctx->indentbase = 1, "T1.7: indentbase should be 1")
delete md

print "PASS: Test 1 - Constructor/Destructor"

'' =====================================================================
'' Test 2: EmitToc with page hierarchy
'' =====================================================================

toclist->ClearList()

dim as CPage ptr pg1, pg2, pg3, pg4

pg1 = toclist->AddNewPage(@"CatPgArray", @"Array Functions", 0)
pg2 = toclist->AddNewPage(@"KeyPgDim", @"DIM (Statement)", 1)
pg3 = toclist->AddNewPage(@"KeyPgRedim", @"REDIM", 1)
pg4 = toclist->AddNewPage(@"CatPgString", @"String Functions", 0)

md = new CWiki2md(@"", 1, sTestDir, paglist, toclist)

dim as integer ret
ret = md->EmitToc(@"test_toc.md")
CHECK(ret = TRUE, "T2.1: EmitToc should return TRUE")

'' Read back and verify
dim as string sContent
dim as integer h
h = freefile
if open(sTestDir + "test_toc.md" for input as #h) = 0 then
	sContent = input(LOF(h), #h)
	close #h
else
	print "FAIL: T2.2: Cannot open output file"
	end 1
end if

CHECK_CONTAINS(sContent, "Table of Contents", "T2.3: TOC should contain heading")
CHECK_CONTAINS(sContent, "Array Functions", "T2.4: TOC should contain top-level page")
CHECK_CONTAINS(sContent, "KeyPgDim.md", "T2.5: TOC link should contain KeyPgDim")
CHECK_CONTAINS(sContent, "KeyPgRedim.md", "T2.6: TOC link should contain KeyPgRedim")
CHECK_CONTAINS(sContent, "String Functions", "T2.7: TOC should contain second top-level page")
CHECK_CONTAINS(sContent, "CatPgArray.md", "T2.8: TOC link should use .md extension")
CHECK_CONTAINS(sContent, "KeyPgDim.md", "T2.9: TOC link should use .md extension")
CHECK_CONTAINS(sContent, "  - [", "T2.10: Level 1 pages should be indented 2 spaces")
CHECK_CONTAINS(sContent, "- [Array Functions]", "T2.11: Level 0 pages should not be indented")

delete md

print "PASS: Test 2 - EmitToc"

'' =====================================================================
'' Test 3: EmitToc with empty toclist
'' =====================================================================

toclist->ClearList()
md = new CWiki2md(@"", 1, sTestDir, paglist, toclist)
ret = md->EmitToc(@"test_empty_toc.md")
CHECK(ret = FALSE, "T3.1: EmitToc on empty toclist should return FALSE")
delete md

print "PASS: Test 3 - EmitToc empty list"

'' =====================================================================
'' Test 4: EmitToc with NULL toclist
'' =====================================================================

md = new CWiki2md(@"", 1, sTestDir, paglist, NULL)
ret = md->EmitToc(@"test_null_toc.md")
CHECK(ret = FALSE, "T4.1: EmitToc on NULL toclist should return FALSE")
delete md

print "PASS: Test 4 - EmitToc NULL list"

'' =====================================================================
'' Test 5: EmitDefPage with KeyPg page (heading + simple text)
'' =====================================================================

paglist->ClearList()
dim as CPage ptr testPage
testPage = new CPage(@"KeyPgTest", @"Test Page", 0)

md = new CWiki2md(@"", 1, sTestDir, paglist, toclist)

'' Manually set up converter and wiki for direct testing
md->ctx->converter = new CWakka2md
md->ctx->wiki = new CWiki

ret = md->EmitDefPage(testPage, @"==simple text==")
CHECK(ret = TRUE, "T5.1: EmitDefPage with KeyPg should return TRUE")

'' Read back and verify
h = freefile
if open(sTestDir + "KeyPgTest.md" for input as #h) = 0 then
	sContent = input(LOF(h), #h)
	close #h
else
	print "FAIL: T5.2: Cannot open output file"
	end 1
end if

CHECK_CONTAINS(sContent, "#", "T5.3: Output should have heading marker")
CHECK_CONTAINS(sContent, "Test Page", "T5.4: Output should have page title")
CHECK_CONTAINS(sContent, "simple text", "T5.5: Output should have body content")

delete md
delete testPage

print "PASS: Test 5 - EmitDefPage KeyPg"

'' =====================================================================
'' Test 6: EmitDefPage with ProPg page
'' =====================================================================

dim as CPage ptr testProPg
testProPg = new CPage(@"ProPgTest", @"Pro Test")

md = new CWiki2md(@"", 1, sTestDir, paglist, toclist)
md->ctx->converter = new CWakka2md
md->ctx->wiki = new CWiki

ret = md->EmitDefPage(testProPg, @"some text")
CHECK(ret = TRUE, "T6.1: EmitDefPage with ProPg should return TRUE")

'' Read back
h = freefile
if open(sTestDir + "ProPgTest.md" for input as #h) = 0 then
	sContent = input(LOF(h), #h)
	close #h
else
	print "FAIL: T6.2: Cannot open output file"
	end 1
end if

CHECK_CONTAINS(sContent, "Pro Test", "T6.3: ProPg title should be in output")

delete md
delete testProPg

print "PASS: Test 6 - EmitDefPage ProPg"

'' =====================================================================
'' Test 7: EmitDefPage with regular page
'' =====================================================================

dim as CPage ptr testStd
testStd = new CPage(@"CatPgTest", @"Standard Page")

md = new CWiki2md(@"", 1, sTestDir, paglist, toclist)
md->ctx->converter = new CWakka2md
md->ctx->wiki = new CWiki

ret = md->EmitDefPage(testStd, @"plain content")
CHECK(ret = TRUE, "T7.1: EmitDefPage with regular page should return TRUE")

'' Read back
h = freefile
if open(sTestDir + "CatPgTest.md" for input as #h) = 0 then
	sContent = input(LOF(h), #h)
	close #h
else
	print "FAIL: T7.2: Cannot open output file"
	end 1
end if

CHECK_CONTAINS(sContent, "Standard Page", "T7.3: Regular page title should be in output")
CHECK_CONTAINS(sContent, "plain content", "T7.4: Regular page body should be in output")

delete md
delete testStd

print "PASS: Test 7 - EmitDefPage regular page"

'' =====================================================================
'' Test 8: EmitDefPage with NULL page
'' =====================================================================

md = new CWiki2md(@"", 1, sTestDir, paglist, toclist)
md->ctx->converter = new CWakka2md
md->ctx->wiki = new CWiki

ret = md->EmitDefPage(NULL, @"test")
CHECK(ret = FALSE, "T8.1: EmitDefPage with NULL page should return FALSE")
delete md

print "PASS: Test 8 - EmitDefPage NULL page"

'' =====================================================================
'' Test 9: EmitDefPage with NULL converter
'' =====================================================================

testStd = new CPage(@"TestPage", @"Test")
md = new CWiki2md(@"", 1, sTestDir, paglist, toclist)
md->ctx->wiki = new CWiki
md->ctx->converter = NULL

ret = md->EmitDefPage(testStd, @"test")
CHECK(ret = FALSE, "T9.1: EmitDefPage with NULL converter should return FALSE")
delete md
delete testStd

print "PASS: Test 9 - EmitDefPage NULL converter"

'' =====================================================================
'' Test 10: EmitDefPage with empty body
'' =====================================================================

testStd = new CPage(@"TestPage2", @"Test2")
md = new CWiki2md(@"", 1, sTestDir, paglist, toclist)
md->ctx->converter = new CWakka2md
md->ctx->wiki = new CWiki

ret = md->EmitDefPage(testStd, @"")
CHECK(ret = FALSE, "T10.1: EmitDefPage with empty body should return FALSE")
delete md
delete testStd

print "PASS: Test 10 - EmitDefPage empty body"

'' =====================================================================
'' Test 11: EmitDefPage with DocToc page (uses md_doctoc template)
'' =====================================================================

dim as CPage ptr testDocToc
testDocToc = new CPage(@"DocToc", @"Table of Contents Page")

md = new CWiki2md(@"", 1, sTestDir, paglist, toclist)
md->ctx->converter = new CWakka2md
md->ctx->wiki = new CWiki

ret = md->EmitDefPage(testDocToc, @"toc content")
CHECK(ret = TRUE, "T11.1: EmitDefPage with DocToc should return TRUE")

'' Read back - DocToc uses md_doctoc template
h = freefile
if open(sTestDir + "DocToc.md" for input as #h) = 0 then
	sContent = input(LOF(h), #h)
	close #h
else
	print "FAIL: T11.2: Cannot open DocToc output file"
	end 1
end if

CHECK_CONTAINS(sContent, "Table of Contents", "T11.3: DocToc template should have TOC heading")

delete md
delete testDocToc

print "PASS: Test 11 - EmitDefPage DocToc"

'' =====================================================================
'' Test 12: Emit() full flow (basic sanity)
'' =====================================================================

'' Set up empty paglist (no pages to load)
paglist->ClearList()
toclist->ClearList()
'' Add a simple page to toclist
toclist->AddNewPage(@"CatPgTest", @"Test Category", 0)

md = new CWiki2md(@"", 1, sTestDir, paglist, toclist)

ret = md->Emit()
CHECK(ret = TRUE, "T12.1: Emit should return TRUE")

'' After Emit, converter and wiki should be cleaned up
CHECK(md->ctx->converter = NULL, "T12.2: converter should be NULL after Emit")
CHECK(md->ctx->wiki = NULL, "T12.3: wiki should be NULL after Emit")

delete md

print "PASS: Test 12 - Emit full flow"

'' =====================================================================
'' Test 13: EmitToc uses GetFormattedTitle
'' =====================================================================

toclist->ClearList()
toclist->AddNewPage(@"KeyPgFormatTest", @"FORMAT (Test)", 0)

md = new CWiki2md(@"", 1, sTestDir, paglist, toclist)
ret = md->EmitToc(@"test_formatted_toc.md")
CHECK(ret = TRUE, "T13.1: EmitToc with formatted title should succeed")

h = freefile
if open(sTestDir + "test_formatted_toc.md" for input as #h) = 0 then
	sContent = input(LOF(h), #h)
	close #h
else
	print "FAIL: T13.2: Cannot open file"
	end 1
end if

CHECK_CONTAINS(sContent, "Format", "T13.3: Should contain formatted title")
delete md

print "PASS: Test 13 - EmitToc formatted titles"

'' =====================================================================
'' Cleanup test output directory
'' =====================================================================
kill sTestDir + "*.md"

print ""
print "All tests passed!"

end 0
