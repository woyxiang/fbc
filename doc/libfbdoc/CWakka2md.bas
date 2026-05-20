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


'' CWakka2md - convert wakka format markup to GFM markdown
''

#include once "fbdoc_defs.bi"
#include once "fbdoc_string.bi"
#include once "CWiki.bi"
#include once "CWakka2md.bi"
#include once "fbdoc_keywords.bi"

#include once "CFbCode.bi"

namespace fb.fbdoc

	#undef iif

	'' :::::
	private function iif _
		( _
			byval c as integer, _
			byref a as string, _
			byref b as string _
		) as string

		if (c) then
			return a
		else
			return b
		end if

	end function

	'' :::::
	type CWakka2mdCtx_

		as zstring ptr page
		as integer indentbase
		as integer tagflags(0 to WIKI_TAGS - 1)
		as integer tagGenTb(0 to WIKI_TOKENS - 1)
		as integer nlcnt
		as integer skipnl
		as integer newlevel
		as integer level
		as integer newindent
		as integer indent
		as string noteLabel
		as string boxLeftBuf
		as string boxRightBuf
		as integer inBoxLeft
		as integer inBoxRight
		as integer inNote
		as integer noteIsBlock
		as CFbCode ptr fbcode

	end type

	'' :::::
	private function _extractNoteLabel _
		( _
			byval ctx as CWakka2mdCtx ptr, _
			byref sBuf as string _
		) as string

		'' Look backwards in sBuf for "!!Xxx" pattern near the end
		dim as integer i, n, j, found
		dim as string label

		found = 0
		n = len(sBuf)

		'' Search for "!!" from the end backwards
		for i = n - 1 to 1 step -1
			if( sBuf[i-1] = asc("!") and sBuf[i] = asc("!") ) then
				'' Found "!!", check if followed by alpha chars
				j = i + 1
				label = ""
				while( j < n )
					if( (sBuf[j] >= asc("A") and sBuf[j] <= asc("Z")) or _
					    (sBuf[j] >= asc("a") and sBuf[j] <= asc("z")) ) then
						label += chr(sBuf[j])
						j += 1
					else
						exit while
					end if
				wend

				if( len(label) > 0 ) then
					'' Remove "!!Xxx" from sBuf
					dim as integer stripLen = (j - i + 1)
					sBuf = left(sBuf, i - 1) + mid(sBuf, j + 1)
					return label
				end if

				'' "!!" with no alpha after it - strip the !!
				sBuf = left(sBuf, i - 1)
				return "Note"
			end if
		next

		return "Note"

	end function

	'' :::::
	private function _closeList _
		( _
			byval ctx as CWakka2mdCtx ptr _
		) as string

		dim text as string

		text = ""

		while( ctx->level > 0 )
			ctx->level -= 1
			text += !"\n"
		wend

		return text

	end function

	'' :::::
	private function _closeTags _
		( _
			byval ctx as CWakka2mdCtx ptr, _
			byval textIn as zstring ptr _
		) as string

		dim as string text

		text = *textIn

		if( ctx->tagFlags(WIKI_TAG_BOLD) and 1 ) then
			ctx->tagFlags(WIKI_TAG_BOLD) -= 1
			text += "**"
		end if

		if( ctx->tagFlags(WIKI_TAG_ITALIC) and 1 ) then
			ctx->tagFlags(WIKI_TAG_ITALIC) -= 1
			text += "*"
		end if

		if( ctx->tagFlags(WIKI_TAG_UNDERLINE) and 1 ) then
			ctx->tagFlags(WIKI_TAG_UNDERLINE) -= 1
			text += "</u>"
		end if

		if( ctx->tagFlags(WIKI_TAG_MONOSPACE) and 1 ) then
			ctx->tagFlags(WIKI_TAG_MONOSPACE) -= 1
			text += "`"
		end if

		if( ctx->tagFlags(WIKI_TAG_NOTES) and 1 ) then
			ctx->tagFlags(WIKI_TAG_NOTES) -= 1
			if( ctx->noteIsBlock ) then
				text += !"\n\n"
			end if
		end if

		if( ctx->tagFlags(WIKI_TAG_STRIKE) and 1 ) then
			ctx->tagFlags(WIKI_TAG_STRIKE) -= 1
			text += "~~"
		end if

		if( ctx->tagFlags(WIKI_TAG_KEYS) and 1 ) then
			ctx->tagFlags(WIKI_TAG_KEYS) -= 1
			text += "</kbd>"
		end if

		if( ctx->tagFlags(WIKI_TAG_CENTER) and 1 ) then
			ctx->tagFlags(WIKI_TAG_CENTER) -= 1
			text += "</center>"
		end if

		if( ctx->tagFlags(WIKI_TAG_HEADER) and 1 ) then
			ctx->tagFlags(WIKI_TAG_HEADER) -= 1
			text += !"\n\n"
		end if

		while( ctx->level > 0 )
			ctx->level -= 1
			text += !"\n"
		wend

		while( ctx->indent > 0 )
			ctx->indent -= 1
		wend

		return text

	end function

	'' :::::
	private function _linkToMd _
		( _
			byval ctx as CWakka2mdCtx ptr, _
			byval url as zstring ptr, _
			byval text as zstring ptr _
		) as string

		dim ext as string
		dim displayText as string

		if ( url = NULL ) then
			return ""
		end if

		'' Check if protocol URL (contains ":")
		if( instr( *url, ":" ) > 0 ) then
			ext = ""
		else
			ext = ".md"
		end if

		'' If no display text (no pipe), use URL as display text
		if( len(*text) = 0 ) then
			displayText = *url
		else
			displayText = *text
		end if

		'' KeyPg pages: format the display title
		if( lcase(left( *url, 5 )) = "keypg" ) then
			displayText = FormatPageTitle( displayText )
		end if

		return "[" + displayText + "](" + *url + ext + ")"

	end function

	'' :::::
	private function _index_cells _
		( _
			byval text as zstring ptr, _
			byval cellTb as zstring ptr ptr ptr _
		) as integer

		dim as integer i, n = 0

		if( text = NULL ) then
			return n
		end if

		n += 1
		i = 0
		while( text[i] )
			if( text[i] = asc(";") ) then
				n += 1
			end if
			i += 1
		wend

		if( cellTb ) then

			*cellTb = Callocate( n * sizeof( zstring ptr ) )

			n = 0
			i = 0
			(*cellTb)[n] = text
			while( text[i] )
				if( text[i] = asc(";") ) then
					n += 1
					(*cellTb)[n] = text + i + 1
					text[i] = 0
				end if
				i += 1
			wend
			n += 1

		end if

		return n

	end function

	'' :::::
	private function _actionGenTable _
		( _
			byval ctx as CWakka2mdCtx ptr, _
			byval paramsTb as WikiToken_Action ptr _
		) as string

		dim as string res, cellData, strCols, cell
		dim as zstring ptr ptr cellTb
		dim as integer n, cols, col, i, j

		res = _closeList( ctx )

		cellData = paramsTb->GetParam( "cells" )
		strCols = paramsTb->GetParam( "columns" )

		n = _index_cells( cellData, @cellTb )

		if( len( strCols ) > 0 ) then
			cols = val( strCols )
		else
			cols = 1
		end if

		if( n = 0 or cols = 0 ) then
			if( cellTb ) then
				Deallocate cellTb
			end if
			return res
		end if

		'' GFM table: header row from first 'cols' cells
		res += "|"
		for i = 0 to cols - 1
			if( i < n ) then
				cell = *cellTb[i]
			else
				cell = ""
			end if
			if( cell = "###" ) then
				res += " |"
			else
				res += " " + cell + " |"
			end if
		next

		'' Separator row
		res += !"\n|"
		for i = 1 to cols
			res += "------|"
		next

		'' Data rows
		col = 1
		for i = cols to n - 1
			if( col = 1 ) then
				res += !"\n|"
			end if
			cell = *cellTb[i]
			if( cell = "###" ) then
				res += " |"
			else
				res += " " + cell + " |"
			end if
			col += 1
			if( col > cols ) then
				col = 1
			end if
		next

		'' Pad incomplete row
		if( col > 1 ) then
			while( col <= cols )
				res += " |"
				col += 1
			wend
		end if

		res += !"\n\n"

		if( cellTb ) then
			Deallocate cellTb
		end if

		return res

	end function

	'' :::::
	private function _actionGenImage _
		( _
			byval ctx as CWakka2mdCtx ptr, _
			byval paramsTb as WikiToken_Action ptr _
		) as string

		dim as string res, strAlt, strUrl

		strAlt = paramsTb->GetParam( "alt" )
		strUrl = paramsTb->GetParam( "url" )

		'' Always generate image tag (Q5=B: don't check file existence)
		strUrl = "images/" + GetBaseName( strUrl )

		res = "!"

		if( len(strAlt) > 0 ) then
			res += "[" + strAlt + "]"
		else
			res += "[]"
		end if

		res += "(" + strUrl + ")"

		return res

	end function

	'' :::::
	private function _actionGenColor _
		( _
			byval ctx as CWakka2mdCtx ptr, _
			byval paramsTb as WikiToken_Action ptr _
		) as string

		dim as string res, sColor, sText

		sColor = paramsTb->GetParam( "c" )
		sText = paramsTb->GetParam( "text" )

		'' Ignore color markup, just output text
		if( sText > "" ) then
			res = sText
		else
			res = ""
		end if

		return res

	end function

	'' :::::
	private function _actionGenAnchor _
		( _
			byval ctx as CWakka2mdCtx ptr, _
			byval paramsTb as WikiToken_Action ptr _
		) as string

		dim as string res, sName, sTarget, sLink
		dim as integer pipePos

		sName = paramsTb->GetParam( "name" )

		pipePos = instr( sName, "|" )
		if( pipePos = 0 ) then
			'' Pure anchor: ignore in GFM (headings auto-generate ids)
			res = _closeList( ctx )
			return res
		end if

		'' anchor with pipe: internal link [display](#target)
		sTarget = left(sName, pipePos - 1)
		sLink = mid(sName, pipePos + 1)

		return res + "[" + sLink + "](#" + sTarget + ")"

	end function

	'' :::::
	private function _actionToMd _
		( _
			byval ctx as CWakka2mdCtx ptr, _
			byval actionname as zstring ptr, _
			byval paramsTb as WikiToken_Action ptr _
		) as string

		select case lcase(*actionname)
		case "fbdoc"
			return ""
		case "table"
			return _actionGenTable( ctx, paramsTb )
		case "image"
			return _actionGenImage( ctx, paramsTb )
		case "anchor"
			return _actionGenAnchor( ctx, paramsTb )
		case "color", "colour"
			return _actionGenColor( ctx, paramsTb )
		case else
			return ""
		end select
	end function

	'' :::::
	private function _tokenToMd _
		( _
			byval ctx as CWakka2mdCtx ptr, _
			byval token as WikiToken ptr _
		) as string

		dim as string res, x
		dim as integer dogen, i

		res = ""

		select case as const token->id
		case WIKI_TOKEN_NEWLINE
			ctx->nlcnt += 1

			if( ctx->skipnl = false ) then
				res += !"\n"
			end if

			ctx->skipnl = false
			ctx->newlevel = 0
			ctx->newindent = 0
			return res

		case WIKI_TOKEN_INDENT
			ctx->newindent = (token->indent->level - ctx->indentbase)
			if( ctx->newindent < 0 ) then
				ctx->newindent = 0
			end if
			ctx->newlevel = 0
			if( ctx->newindent <> ctx->indent ) then
				ctx->skipnl = true
			else
				ctx->skipnl = false
			end if
			return res

		case WIKI_TOKEN_LIST
			ctx->newindent = 0
			ctx->newlevel = token->indent->level
			if( ctx->newlevel < 0 ) then
				ctx->newlevel = 0
			end if

		end select

		'' Adjust levels
		while( ctx->level > ctx->newlevel )
			ctx->level -= 1
			res += !"\n"
		wend
		while( ctx->indent > ctx->newindent )
			ctx->indent -= 1
		wend

		if( token->id = WIKI_TOKEN_NEWLINE ) then
			return res
		end if

		while( ctx->level < ctx->newlevel )
			ctx->level += 1
			res += !"\n"
		wend
		while( ctx->indent < ctx->newindent )
			ctx->indent += 1
		wend

		ctx->nlcnt = 0
		ctx->skipnl = false

		dogen = ctx->tagGenTb(token->id)

		select case as const token->id
		case WIKI_TOKEN_NULL
			return ""

		case WIKI_TOKEN_LT
			res += "&lt;"
			return res

		case WIKI_TOKEN_GT
			res += "&gt;"
			return res

		case WIKI_TOKEN_KBD
			ctx->tagFlags(WIKI_TAG_KEYS) += 1
			res += iif(ctx->tagFlags(WIKI_TAG_KEYS) and 1, "<kbd>", "</kbd>")
			return res

		case WIKI_TOKEN_BOLD
			ctx->tagFlags(WIKI_TAG_BOLD) += 1
			res += iif(ctx->tagFlags(WIKI_TAG_BOLD) and 1, "**", "**")
			return res

		case WIKI_TOKEN_BOLD_SECTION
			ctx->tagFlags(WIKI_TAG_BOLD) += 1
			res += iif(ctx->tagFlags(WIKI_TAG_BOLD) and 1, "**", "**")
			return res

		case WIKI_TOKEN_ITALIC
			ctx->tagFlags(WIKI_TAG_ITALIC) += 1
			res += iif(ctx->tagFlags(WIKI_TAG_ITALIC) and 1, "*", "*")
			return res

		case WIKI_TOKEN_UNDERLINE
			ctx->tagFlags(WIKI_TAG_UNDERLINE) += 1
			res += iif(ctx->tagFlags(WIKI_TAG_UNDERLINE) and 1, "<u>", "</u>")
			return res

		case WIKI_TOKEN_MONOSPACE:
			ctx->tagFlags(WIKI_TAG_MONOSPACE) += 1
			res += iif(ctx->tagFlags(WIKI_TAG_MONOSPACE) and 1, "`", "`")
			return res

		case WIKI_TOKEN_STRIKE:
			ctx->tagFlags(WIKI_TAG_STRIKE) += 1
			res += iif(ctx->tagFlags(WIKI_TAG_STRIKE) and 1, "~~", "~~")
			return res

		case WIKI_TOKEN_CENTER:
			ctx->tagFlags(WIKI_TAG_CENTER) += 1
			res += iif(ctx->tagFlags(WIKI_TAG_CENTER) and 1, "<center>", "</center>")
			return res

		case WIKI_TOKEN_NOTES
			ctx->tagFlags(WIKI_TAG_NOTES) += 1
			if( ctx->tagFlags(WIKI_TAG_NOTES) and 1 ) then
				'' Opening NOTES
				if( ctx->noteIsBlock ) then
					res += "> **" + ctx->noteLabel + ":** "
				else
					res += "*" + ctx->noteLabel + ":* "
				end if
			else
				'' Closing NOTES - handled in gen()/_closeTags
			end if
			return res

		case WIKI_TOKEN_LINK
			res += _linkToMd( ctx, token->link->url, token->text )
			return res

		case WIKI_TOKEN_LIST
			'' Build list item prefix with proper indentation
			x = ""
			for i = 1 to (ctx->level - 1)
				x += "  "
			next
			if( ctx->level > 0 ) then
				x += "- "
			end if
			res += x
			return res

		case WIKI_TOKEN_TEXT, WIKI_TOKEN_RAW
			res += token->text
			return res

		case WIKI_TOKEN_ACTION
			res += _actionToMd( ctx, token->action->name, token->action )
			return res

		end select

		res += _closeList( ctx )
		ctx->skipnl = TRUE

		select case ( token->id )
		case WIKI_TOKEN_FORCENL:
			res += !"\n\n"
			return res

		case WIKI_TOKEN_HORZLINE:
			if( dogen ) then
				res += "---" + !"\n\n"
			end if
			return res

		case WIKI_TOKEN_CLEAR:
			res += !"\n\n"
			return res

		case WIKI_TOKEN_HEADER:
			ctx->skipnl = FALSE
			ctx->tagFlags(WIKI_TAG_HEADER) += 1
			if ctx->tagFlags(WIKI_TAG_HEADER) and 1 then
				'' Opening header: output # marks based on level
				dim as integer hlevel, hashcnt
				hlevel = token->header->level
				hashcnt = 7 - hlevel
				if( hashcnt < 1 ) then hashcnt = 1
				if( hashcnt > 6 ) then hashcnt = 6
				for i = 1 to hashcnt
					res += "#"
				next
				res += " "
			else
				'' Closing header: output blank line
				res += !"\n\n"
			end if
			return res

		case WIKI_TOKEN_PRE:
			res += !"\n\n```" + !"\n" + token->text + !"\n```\n\n"
			return res

		case WIKI_TOKEN_CODE:
			'' Check for language in code token
			if( token->code <> NULL ) then
				if( len(token->code->lang) > 0 ) then
					res += !"\n\n```" + token->code->lang + !"\n" + token->text + !"\n```\n\n"
					return res
				end if
			end if
			res += !"\n\n```" + !"\n" + token->text + !"\n```\n\n"
			return res

		case WIKI_TOKEN_BOXLEFT:
			'' Handled in gen() by buffering
			return res

		case WIKI_TOKEN_BOXRIGHT:
			'' Handled in gen() by buffering
			return res

		end select

		return res

	end function

	'' :::::
	constructor CWakka2md _
		( _
		)

		dim i as integer = any

		ctx = new CWakka2mdCtx

		ctx->page = NULL
		ctx->indentbase = 0

		for i = 0 to WIKI_TAGS - 1
			ctx->tagflags(i) = 0
		next

		for i = 0 to WIKI_TOKENS - 1
			ctx->tagGenTb(i) = TRUE
		next

		ctx->nlcnt = 0
		ctx->skipnl = 0
		ctx->newlevel = 0
		ctx->level = 0
		ctx->newindent = 0
		ctx->indent = 0
		ctx->noteLabel = "Note"
		ctx->boxLeftBuf = ""
		ctx->boxRightBuf = ""
		ctx->inBoxLeft = 0
		ctx->inBoxRight = 0
		ctx->inNote = 0
		ctx->noteIsBlock = 0
		ctx->fbcode = new CFbCode

		ZSet @ctx->page, @""

	end constructor

	'' :::::
	destructor CWakka2md _
		( _
		)

		if( ctx = NULL ) then
			exit destructor
		end if

		ZFree @ctx->page

		delete ctx->fbcode

		delete ctx

	end destructor

	'' :::::
	sub CWakka2md.setIndentBase _
		( _
			byval value as integer _
		)

		ctx->indentbase = value

	end sub

	'' :::::
	sub CWakka2md.setTagDoGen _
		( _
			byval token_id as integer, _
			byval value as integer _
		)

		ctx->tagGenTb( token_id ) = value

	end sub

	'' :::::
	function CWakka2md.gen _
		( _
			byval page as zstring ptr, _
			byval wiki as CWiki ptr _
		) as string

		dim as integer i
		dim as string s, tokenResult
		dim as Clist ptr tokenlist
		dim as WikiToken ptr token

		ZSet @ctx->page, page

		for i = 0 to WIKI_TAGS - 1
			ctx->tagFlags( i ) = 0
		next

		s = ""
		ctx->nlcnt = 0
		ctx->skipnl = TRUE
		ctx->indent = 0
		ctx->level = 0
		ctx->newlevel = 0
		ctx->newindent = 0
		ctx->inBoxLeft = 0
		ctx->inBoxRight = 0
		ctx->inNote = 0
		ctx->noteIsBlock = 0
		ctx->noteLabel = "Note"
		ctx->boxLeftBuf = ""
		ctx->boxRightBuf = ""

		tokenlist = wiki->GetTokenList()
		token = tokenlist->GetHead()
		while( token <> NULL )

			select case as const token->id

			case WIKI_TOKEN_BOXLEFT
				ctx->tagFlags(WIKI_TAG_BOXLEFT) += 1
				if ctx->tagFlags(WIKI_TAG_BOXLEFT) and 1 then
					'' Opening BOXLEFT: clear buffer, start buffering
					ctx->boxLeftBuf = ""
					ctx->inBoxLeft = TRUE
					ctx->inBoxRight = FALSE
				else
					'' Closing BOXLEFT: stop buffering
					ctx->inBoxLeft = FALSE
				end if
				token = tokenlist->GetNext( token )
				continue while

			case WIKI_TOKEN_BOXRIGHT
				if ctx->tagFlags(WIKI_TAG_BOXLEFT) and 1 then
					'' BOXRIGHT after BOXLEFT - merge both buffers
					if( ctx->tagFlags(WIKI_TAG_BOXRIGHT) and 1 ) then
						'' Already opened, now closing
						ctx->tagFlags(WIKI_TAG_BOXRIGHT) -= 1
					else
						ctx->tagFlags(WIKI_TAG_BOXRIGHT) += 1
					end if

					'' Merge both buffers into output
					dim as string leftCol, rightCol
					dim as integer k
					leftCol = ctx->boxLeftBuf
					rightCol = ctx->boxRightBuf

					'' Replace newlines with spaces in columns
					for k = 0 to len(leftCol) - 1
						if( leftCol[k] = 10 ) then
							leftCol[k] = asc(" ")
						end if
					next
					for k = 0 to len(rightCol) - 1
						if( rightCol[k] = 10 ) then
							rightCol[k] = asc(" ")
						end if
					next

					'' Trim trailing/leading whitespace
					leftCol = trim(leftCol)
					rightCol = trim(rightCol)

					s += !"\n\n| " + leftCol + " | " + rightCol + " |" + !"\n\n"
					ctx->boxLeftBuf = ""
					ctx->boxRightBuf = ""
					ctx->inBoxLeft = FALSE
					ctx->inBoxRight = FALSE
					ctx->skipnl = TRUE
				else
					'' Standalone BOXRIGHT (no BOXLEFT)
					ctx->tagFlags(WIKI_TAG_BOXRIGHT) += 1
					if ctx->tagFlags(WIKI_TAG_BOXRIGHT) and 1 then
						ctx->inBoxRight = TRUE
						ctx->boxRightBuf = ""
					else
						ctx->inBoxRight = FALSE
					end if
				end if
				token = tokenlist->GetNext( token )
				continue while

			case WIKI_TOKEN_NOTES
				'' Detect block vs inline for NOTES before processing
				if( ctx->tagFlags(WIKI_TAG_NOTES) = 0 ) then
					'' About to open NOTES
					if( ctx->nlcnt >= 1 or ctx->skipnl ) then
						ctx->noteIsBlock = TRUE
					else
						ctx->noteIsBlock = FALSE
					end if
					ctx->noteLabel = _extractNoteLabel( ctx, s )
					ctx->inNote = 1
				else
					'' About to close NOTES
					ctx->inNote = 0
				end if
				'' Fall through to normal token processing
				tokenResult = _tokenToMd( ctx, token )
				goto appendResult

			end select

			tokenResult = _tokenToMd( ctx, token )

			appendResult:

			'' Route output based on buffer mode
			if( ctx->inBoxLeft ) then
				ctx->boxLeftBuf += tokenResult
			elseif( ctx->inBoxRight ) then
				ctx->boxRightBuf += tokenResult
			else
				s += tokenResult
			end if

			token = tokenlist->GetNext( token )
		wend

		return _closeTags( ctx, s )

	end function

end namespace
