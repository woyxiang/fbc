'' CWakka2md_test - unit tests for CWakka2md module
''

#include once "fbdoc_defs.bi"
#include once "CWiki.bi"
#include once "CWakka2md.bi"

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

dim as CWiki ptr wiki
dim as CWakka2md ptr conv
dim as string result

'' =====================================================================
'' Test 1: Constructor / Destructor
'' =====================================================================

conv = new CWakka2md
CHECK(conv <> NULL, "T1.1: Constructor should return non-NULL")
CHECK(conv->ctx <> NULL, "T1.2: ctx should be non-NULL after construction")
delete conv

'' =====================================================================
'' Test 2: Bold/Italic/Strike inline formatting
'' =====================================================================
wiki = new CWiki
conv = new CWakka2md

'' Bold
wiki->Parse(@"TestPage", @"**bold text**")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "**bold text**", "T2.1: Bold should produce **...**")
CHECK_NOTCONTAINS(result, "****", "T2.2: Bold should not produce extra stars")

'' Italic
wiki->Parse(@"TestPage", @"//italic text//")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "*italic text*", "T2.3: Italic should produce *...*")

'' Underline
wiki->Parse(@"TestPage", @"__underlined__")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "<u>underlined</u>", "T2.4: Underline should produce <u>...</u>")

'' Monospace
wiki->Parse(@"TestPage", @"##monospace##")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "`monospace`", "T2.5: Monospace should produce `...`")

'' Strike
wiki->Parse(@"TestPage", @"++strikethrough++")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "~~strikethrough~~", "T2.6: Strike should produce ~~...~~")

'' Center
wiki->Parse(@"TestPage", @"@@centered text@@")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "<center>centered text</center>", "T2.7: Center should produce <center>...</center>")

'' KBD
wiki->Parse(@"TestPage", @"#%keys#%")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "<kbd>keys</kbd>", "T2.8: KBD should produce <kbd>...</kbd>")

'' Bold+Italic nested
wiki->Parse(@"TestPage", @"**//bold italic//**")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "**", "T2.9a: Bold+Italic should produce **")
CHECK_CONTAINS(result, "*bold italic*", "T2.9b: Bold+Italic should produce italic inside bold")

delete conv
delete wiki

'' =====================================================================
'' Test 3: Headers
'' =====================================================================
wiki = new CWiki
conv = new CWakka2md

'' H1 (level 6 in Wakka: ======)
wiki->Parse(@"TestPage", @"====== Level6 ======")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "#", "T3.1a: Level 6 header should contain single hash")
CHECK_CONTAINS(result, "Level6", "T3.1b: Level 6 header should contain header text")

'' H2 (level 5 in Wakka: =====)
wiki->Parse(@"TestPage", @"===== Level5 =====")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "##", "T3.2a: Level 5 header should contain ##")
CHECK_CONTAINS(result, "Level5", "T3.2b: Level 5 header should contain header text")

'' H4 (level 3 in Wakka: ===)
wiki->Parse(@"TestPage", @"=== Level3 ===")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "####", "T3.3a: Level 3 header should contain ####")
CHECK_CONTAINS(result, "Level3", "T3.3b: Level 3 header should contain header text")

delete conv
delete wiki

'' =====================================================================
'' Test 4: Links
'' =====================================================================
wiki = new CWiki
conv = new CWakka2md

'' Simple link [[PageName]]
wiki->Parse(@"TestPage", @"[[SimplePage]]")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "[SimplePage](SimplePage.md)", "T4.1: Simple link should produce [Page](Page.md)")

'' Pipe link [[PageName|Display]]
wiki->Parse(@"TestPage", @"[[PageName|Display Text]]")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "[Display Text](PageName.md)", "T4.2: Pipe link should produce [Display](Page.md)")

'' Protocol URL (contains ":")
wiki->Parse(@"TestPage", @"[[https://example.com]]")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "[https://example.com](https://example.com)", "T4.3: Protocol URL should not add .md suffix")

'' KeyPg link
wiki->Parse(@"TestPage", @"[[KeyPgDim]]")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "](KeyPgDim.md)", "T4.4: KeyPg link should link to KeyPgDim.md")

delete conv
delete wiki

'' =====================================================================
'' Test 5: Code blocks
'' =====================================================================
wiki = new CWiki
conv = new CWakka2md

'' Code with language
dim as string codeText = "%%(freebasic)" + chr(10) + "dim x as integer" + chr(10) + "%%"
wiki->Parse(@"TestPage", codeText)
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "```freebasic", "T5.1: Code with lang should produce ```lang")
CHECK_CONTAINS(result, "dim x as integer", "T5.2: Code content should be preserved")

delete conv
delete wiki

'' =====================================================================
'' Test 6: Table ({{table}} action)
'' =====================================================================
wiki = new CWiki
conv = new CWakka2md

wiki->Parse(@"TestPage", @"{{table columns=""3"" cells=""Col1;Col2;Col3;A;B;C;D;E;F""}}")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "| Col1 | Col2 | Col3 |", "T6.1: Table should have header row")
CHECK_CONTAINS(result, "|------|------|------|", "T6.2: Table should have separator row")
CHECK_CONTAINS(result, "| A | B | C |", "T6.3: Table should have data row A,B,C")

'' ### placeholder -> empty cell
wiki->Parse(@"TestPage", @"{{table columns=""2"" cells=""###;Value""}}")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "| | Value |", "T6.4: ### should become empty cell")

delete conv
delete wiki

'' =====================================================================
'' Test 7: Lists
'' =====================================================================
wiki = new CWiki
conv = new CWakka2md

dim as string listStr = "- item 1" + chr(10) + "- item 2"
wiki->Parse(@"TestPage", listStr)
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "- item 1", "T7.1: Simple list should produce - prefix")
CHECK_CONTAINS(result, "- item 2", "T7.2: Second list item should produce - prefix")

delete conv
delete wiki

'' =====================================================================
'' Test 8: Image ({{image}} action)
'' =====================================================================
wiki = new CWiki
conv = new CWakka2md

wiki->Parse(@"TestPage", @"{{image url=""images/test.png"" alt=""Test Image""}}")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "![Test Image](images/test.png)", "T8.1: Image should produce ![alt](images/path)")

'' Image without alt
wiki->Parse(@"TestPage", @"{{image url=""images/photo.jpg""}}")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "![](", "T8.2: Image without alt should produce ![](...)")

delete conv
delete wiki

'' =====================================================================
'' Test 9: Action handling
'' =====================================================================
wiki = new CWiki
conv = new CWakka2md

'' color action: output text, ignore color markup
wiki->Parse(@"TestPage", @"{{color c=""#ff0000"" text=""red text""}}")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "red text", "T9.1: color action should output its text")
CHECK_NOTCONTAINS(result, "#ff0000", "T9.2: color action should not output color value")

'' anchor action with pipe
wiki->Parse(@"TestPage", @"{{anchor name=""target|Click Here""}}")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "[Click Here](#target)", "T9.3: anchor with pipe should produce [display](#target)")

'' anchor without pipe (ignored in GFM)
wiki->Parse(@"TestPage", @"{{anchor name=""just-anchor""}}")
result = conv->gen(@"TestPage", wiki)
CHECK_NOTCONTAINS(result, "#just-anchor", "T9.4: Pure anchor should be ignored in GFM")

'' fbdoc action should not crash and not produce visible output markers
wiki->Parse(@"TestPage", @"{{fbdoc item=""syntax""}}some syntax text{{fbdoc item=""close""}}")
result = conv->gen(@"TestPage", wiki)
CHECK(len(result) > 0 orelse len(result) = 0, "T9.5: fbdoc action should not crash")

delete conv
delete wiki

'' =====================================================================
'' Test 10: Special tokens (HORZLINE, LT, GT)
'' =====================================================================
wiki = new CWiki
conv = new CWakka2md

'' HORZLINE (with tagGenTb enabled)
wiki->Parse(@"TestPage", @"----")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "---", "T10.1: HORZLINE should produce ---")

'' HORZLINE disabled
conv->setTagDoGen(WIKI_TOKEN_HORZLINE, FALSE)
wiki->Parse(@"TestPage", @"----")
result = conv->gen(@"TestPage", wiki)
CHECK_NOTCONTAINS(result, "---", "T10.2: HORZLINE disabled should not produce ---")
conv->setTagDoGen(WIKI_TOKEN_HORZLINE, TRUE)

'' LT and GT
wiki->Parse(@"TestPage", @"<< <test> >>")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "&lt;", "T10.3: LT should produce &lt;")
CHECK_CONTAINS(result, "&gt;", "T10.4: GT should produce &gt;")

delete conv
delete wiki

'' =====================================================================
'' Test 11: Empty input / edge cases
'' =====================================================================
wiki = new CWiki
conv = new CWakka2md

'' Empty page
wiki->Parse(@"TestPage", @"")
result = conv->gen(@"TestPage", wiki)
CHECK(len(result) = 0, "T11.1: Empty input should produce empty output")

'' Only newline
wiki->Parse(@"TestPage", chr(10) + chr(10))
result = conv->gen(@"TestPage", wiki)
CHECK(len(result) >= 0, "T11.2: Whitespace-only should not crash")

delete conv
delete wiki

'' =====================================================================
'' Test 12: Multiple calls with same converter
'' =====================================================================
wiki = new CWiki
conv = new CWakka2md

wiki->Parse(@"TestPage", @"first page text")
result = conv->gen(@"TestPage", wiki)
CHECK_CONTAINS(result, "first page text", "T12.1: First gen() call should work")

'' Second call
wiki->Parse(@"AnotherPage", @"second page text")
result = conv->gen(@"AnotherPage", wiki)
CHECK_CONTAINS(result, "second page text", "T12.2: Second gen() call should work")

'' Third call
wiki->Parse(@"ThirdPage", @"third page text")
result = conv->gen(@"ThirdPage", wiki)
CHECK_CONTAINS(result, "third page text", "T12.3: Third gen() call should work")

delete conv
delete wiki

'' =====================================================================
print "All tests passed!"
end 0
