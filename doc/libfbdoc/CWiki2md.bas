''  fbdoc - FreeBASIC User's Manual Converter/Generator
''	Copyright (C) 2006-2022 The FreeBASIC development team.
''
''	This program is free software; you can redistribute it and/or modify
''	it under the terms of the GNU General Public License as published by
''	the Free Software Foundation; either version 2 of the License, or
''	(at your option) any later version.
''
''	This program is distributed in the hope that it will be useful,
''	but WITHOUT ANY WARRANTY; without even the implied warranty of
''	MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
''	GNU General Public License for more details.
''
''	You should have received a copy of the GNU General Public License
''	along with this program; if not, write to the Free Software
''	Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02111-1301 USA.


'' CWiki2md - emitter for GFM Markdown
''
'' chng: may/2026 written [coderJeff]
''

#include once "fbdoc_defs.bi"
#include once "fbdoc_lang.bi"

#include once "CWiki.bi"
#include once "CWakka2md.bi"

#include once "fbdoc_loader.bi"
#include once "fbdoc_templates.bi"
#include once "fbdoc_keywords.bi"
#include once "fbdoc_string.bi"

#include once "CWiki2md.bi"
#include once "CPage.bi"
#include once "CPageList.bi"

#include once "printlog.bi"

namespace fb.fbdoc

	type CWiki2mdCtx_
		as zstring ptr urlbase
		as integer indentbase
		as zstring ptr outputdir
		as CPageList ptr paglist
		as CPageList ptr toclist
		as CWakka2md ptr converter
		as CWiki ptr wiki
	end type

	'':::::
	constructor CWiki2md _
		( _
			byval urlbase as zstring ptr, _
			byval indentbase as integer, _
			byval outputdir as zstring ptr, _
			byval paglist as CPageList ptr, _
			byval toclist as CPageList ptr _
		)

		ctx = new CWiki2mdCtx
		ctx->urlbase = NULL
		ZSet @ctx->urlbase, urlbase
		ctx->indentbase = indentbase
		ctx->outputdir = NULL
		ZSet @ctx->outputdir, outputdir
		ctx->paglist = paglist
		ctx->toclist = toclist
		ctx->converter = NULL
		ctx->wiki = NULL

	end constructor

	'':::::
	destructor CWiki2md _
		( _
		)
		
		if( ctx = NULL ) then
			exit destructor
		end if

		ZFree @ctx->urlbase
		ZFree @ctx->outputdir

		if( ctx->wiki <> NULL ) then
			delete ctx->wiki
		end if

		delete ctx

	end destructor

	private function _OutputFile _
		( _
			byval ctx as CWiki2mdCtx ptr, _
			byval sFileName as zstring ptr, _
			byval sContent as zstring ptr _
		) as integer

		if( ctx = NULL) then
			return FALSE
		end if

		if( ( sFileName = NULL ) or ( sContent = NULL ) ) then
			return FALSE
		end if

		if( (len(*sFileName) = 0) or (len(*sContent) = 0) ) then
			return FALSE
		end if

		dim as integer h
		dim as string sOutputFile

		sOutputFile = *ctx->outputdir + *sFileName

		h = freefile
		if( open(  sOutputFile for output as #h ) = 0 ) then
			put #h,,*sContent
			close #h
			return TRUE
		end if

		return FALSE

	end function

	'':::::
	function CWiki2md.EmitPages _
		( _
		) as integer

		dim as CPage ptr page
		dim as any ptr page_i
		dim as string sName, sBody
		dim as integer errCount = 0, okCount = 0

		ctx->paglist->ResetEmitted()

		page = ctx->paglist->NewEnum( @page_i )
		while( page )
			if( page->GetEmitted() = FALSE ) then
				sName = page->GetName()
				if( len(sName) > 0 ) then
					sBody = LoadPage( sName, TRUE )
					if( len(sbody) > 0 ) then
						printlog "Emitting: " + page->GetName() + " = '" + page->GetTitle() + "'"
						if this.EmitDefPage( page, sBody ) then
							page->SetEmitted( TRUE )	
						end if
						okCount += 1
					else
						printlog "Error On: " + page->GetName() + " = '" + page->GetTitle() + "'"
						errCount += 1
					end if
				end if
			end if
			page = ctx->paglist->NextEnum( @page_i )
		wend

		printlog str(okCount) + " pages emitted OK"  
		if( errCount > 0 ) then
			printlog str(errCount) + " pages had no content and were skipped"
		end if

		return TRUE

	end function

	'':::::
	function CWiki2md.EmitDefPage _
		( _
			byval page as CPage ptr, _
			byval sbody as zstring ptr _
		) as integer

		dim as string sBodyMd, sHtml, sPageName, sPageTitle

		if( page = NULL ) then
			return FALSE
		end if

		if( ctx->converter = NULL ) then
			return FALSE
		end if

		if( len(*sbody) = 0 ) then
			return FALSE
		end if

		sPageName = page->GetName()

		if( lcase(left(sPageName, 5)) = "keypg" ) then
			ctx->converter->setIndentBase( 1 )
			sPageTitle = FormatPageTitle( page->GetTitle() )
		elseif( lcase(left(sPageName, 5)) = "propg" ) then
			ctx->converter->setIndentBase( 1 )
			sPageTitle = page->GetTitle()
		else
			ctx->converter->setIndentBase( 0 )
			sPageTitle = page->GetTitle()
		end if

		ctx->wiki->Parse( sPageName, sBody ) 

		sBodyMd = ctx->converter->gen( sPageName, ctx->wiki )

		if( lcase(sPageName) = "doctoc" ) then
			sHtml = Templates.Get( "md_doctoc" )
		else
			sHtml = Templates.Get( "md_def" )
		end if

		sHtml = ReplaceSubStr( sHtml, "{$pg_body}", sBodyMd )
		sHtml = ReplaceSubStr( sHtml, "{$pg_title}", sPageTitle )
		sHtml = Lang.ExpandString( sHtml )

		function = _OutputFile( ctx, sPageName + ".md", sHtml )

	end function

	'':::::
	function CWiki2md.EmitToc _
		( _
			byval sTocName as zstring ptr _
		) as integer

		dim as CPage ptr page
		dim as any ptr page_i
		dim as string sEntries, sHtml, sName, sTitle
		dim as integer level

		if( ctx->toclist = NULL ) then
			return FALSE
		end if

		page = ctx->toclist->NewEnum( @page_i )
		while( page )
			sName = page->GetName()
			sTitle = page->GetFormattedTitle()

			if( len(sName) > 0 ) then
				level = page->GetLevel()
				sEntries += space( 2 * level )
				sEntries += "- [" + sTitle + "](" + sName + ".md)" + chr(10)
			end if

			page = ctx->toclist->NextEnum( @page_i )
		wend

		if( len(sEntries) = 0 ) then
			return FALSE
		end if

		sHtml = Templates.Get( "md_doctoc" )
		sHtml = ReplaceSubStr( sHtml, "{$toc_entries}", sEntries )
		sHtml = Lang.ExpandString( sHtml )

		function = _OutputFile( ctx, sTocName, sHtml )

	end function

	'':::::
	function CWiki2md.Emit _
		( _
		) as integer

		ctx->converter = new CWakka2md

		if( ctx->converter = NULL) then
			return FALSE
		end if

		ctx->converter->setTagDoGen( WIKI_TOKEN_HORZLINE, FALSE )
		ctx->converter->setTagDoGen( WIKI_TOKEN_SECT_ITEM, FALSE )

		ctx->wiki = new CWiki

		this.EmitPages()
		this.EmitToc( @"DocToc.md" )

		delete ctx->converter
		ctx->converter = NULL

		delete ctx->wiki
		ctx->wiki = NULL

		return TRUE
	end function

end namespace
