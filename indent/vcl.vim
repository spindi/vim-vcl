" Vim indent file
" Language:	VCL (Fastly and Varnish)

if exists('b:did_indent')
  finish
endif
let b:did_indent = 1

setlocal indentexpr=GetVclIndent()
setlocal indentkeys=0{,0},0),!^F,o,O,0=case,0=default:
setlocal nosmartindent
let b:undo_indent = 'setlocal indentexpr< indentkeys< smartindent<'

if exists('*GetVclIndent')
  finish
endif

let s:cpo_save = &cpo
set cpo&vim

" Regions that can span lines
let s:multiline = '^vcl\%(LongString\|Html\%(String\|Delimiter\)\|BlockComment\|InlineC\%(Delimiter\)\?\)$'
let s:hidden = '^vcl\%(String\|LongString\|Html\%(String\|Delimiter\)\|Comment\|BlockComment\|InlineC\%(Delimiter\)\?\|Macro\)$'
let s:label = '^\s*\%(case\>.*\|default\s*\):\s*$'

" Strings (group 1 is a heredoc delimiter), inline C and comments
let s:token = '\v\{(\w*)"%(.{-}"\1\}|.*$)|"""%(.{-}"""|.*$)|"[^"]*"'
      \ . '|<C\{%(.{-}\}C|.*$)|#.*$|//.*$|/\*%(.{-}\*/|.*$)'

function! s:Region(lnum, col, pattern) abort
  for l:id in synstack(a:lnum, a:col)
    let l:name = synIDattr(l:id, 'name')
    if l:name =~# a:pattern
      return l:name
    endif
  endfor
  return ''
endfunction

" The multi-line region that the line starts inside, or ''.
function! s:Inside(lnum) abort
  if getline(a:lnum) =~# '^\%({\w*"\|"""\|/\*\|C{\)'
    return ''
  endif
  return s:Region(a:lnum, 1, s:multiline)
endfunction

" The line with comments removed and each string replaced by "x".
function! s:Code(lnum) abort
  let l:line = getline(a:lnum)
  let l:region = s:Inside(a:lnum)
  if l:region !=# ''
    let l:col = 1
    while l:col <= len(l:line) && s:Region(a:lnum, l:col, s:multiline) !=# ''
      let l:col += 1
    endwhile
    if l:col > len(l:line)
      return ''
    endif
    let l:line = (l:region =~# 'String\|Html' ? 'x' : '') . strpart(l:line, l:col - 1)
  endif
  let l:line = substitute(l:line, s:token,
        \ '\=submatch(0) =~# ''^[{"]'' ? "x" : ""', 'g')
  return l:line =~# '\S' ? l:line : ''
endfunction

function! s:PrevCode(lnum) abort
  let l:lnum = prevnonblank(a:lnum - 1)
  while l:lnum > 0 && s:Code(l:lnum) ==# ''
    let l:lnum = prevnonblank(l:lnum - 1)
  endwhile
  return l:lnum
endfunction

" Whether the next line starts something new, rather than continuing this one.
function! s:Finished(code) abort
  return a:code =~# '[;{}]\s*$'
        \ || a:code =~# s:label
        \ || a:code =~# '^\s*x\s*:.*,\s*$'
        \ || a:code =~# '^\s*[CW]!\s*$'
endfunction

" The first line of the statement that this line belongs to.
function! s:Start(lnum) abort
  let l:lnum = a:lnum
  while s:Code(l:lnum) !~# '^\s*}'
    let l:prev = s:PrevCode(l:lnum)
    if l:prev == 0 || s:Finished(s:Code(l:prev))
      break
    endif
    let l:lnum = l:prev
  endwhile
  return l:lnum
endfunction

" Indent of the statement that opened the block around the line.
function! s:BlockIndent(lnum) abort
  call cursor(a:lnum, 1)
  let l:open = searchpair('{', '', '}', 'bnW',
        \ 's:Region(line("."), col("."), s:hidden) !=# ""')
  return l:open > 0 ? indent(s:Start(l:open)) : 0
endfunction

function! GetVclIndent() abort
  let l:region = s:Inside(v:lnum)
  if l:region ==# 'vclBlockComment' && getline(v:lnum) =~# '^\s*\*'
    let l:prev = prevnonblank(v:lnum - 1)
    return indent(l:prev) + (getline(l:prev) =~# '^\s*/\*')
  elseif l:region !=# ''
    return -1
  endif

  let l:code = s:Code(v:lnum)
  if l:code =~# '^\s*}'
    return s:BlockIndent(v:lnum)
  elseif l:code =~# s:label
    return s:BlockIndent(v:lnum) + shiftwidth()
  endif

  let l:prev = s:PrevCode(v:lnum)
  if l:prev == 0
    return 0
  endif
  let l:prevcode = s:Code(l:prev)
  let l:indent = indent(s:Start(l:prev))
  if l:prevcode =~# '{\s*$' || l:prevcode =~# s:label
    return l:indent + shiftwidth()
  elseif s:Finished(l:prevcode) || l:code =~# '^\s*[{)]'
    return l:indent
  endif
  return l:indent + shiftwidth()
endfunction

let &cpo = s:cpo_save
unlet s:cpo_save
