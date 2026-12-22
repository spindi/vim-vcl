" Run by test/run.sh. Appends results to $VCL_TEST_OUT.
let s:root = expand('<sfile>:p:h:h')
let s:out = []
let s:failed = 0

function! s:Check(name, want, got) abort
  if a:want ==# a:got
    call add(s:out, 'ok    ' . a:name)
  else
    call add(s:out, printf('FAIL  %s: want %s, got %s', a:name, string(a:want), string(a:got)))
    let s:failed = 1
  endif
endfunction

" Check that every character of {text} has the syntax group {want}. {text}
" follows {before} on the first line that contains both.
function! s:Group(before, text, want) abort
  for l:lnum in range(1, line('$'))
    let l:col = stridx(getline(l:lnum), a:before . a:text)
    if l:col >= 0
      let l:col += len(a:before)
      let l:got = map(range(1, len(a:text)),
            \ 'synIDattr(synID(' . l:lnum . ', l:col + v:val, 1), "name")')
      call s:Check(a:before . '[' . a:text . ']', [a:want], uniq(l:got))
      return
    endif
  endfor
  call s:Check(a:before . a:text, 'present in fixture', 'missing')
endfunction

function! s:Open(name) abort
  execute 'edit!' fnameescape(s:root . '/test/fixtures/' . a:name)
  call add(s:out, '--- ' . a:name)
endfunction

" Flatten the code, reindent it, and expect the original back.
function! s:Reindent(keep) abort
  let l:want = getline(1, '$')
  for l:lnum in range(1, line('$'))
    if getline(l:lnum) !~# a:keep
      call setline(l:lnum, substitute(getline(l:lnum), '^\s\+', '', ''))
    endif
  endfor
  setlocal expandtab
  silent normal! gg=G
  let l:got = getline(1, '$')
  for l:i in range(len(l:want))
    if l:want[l:i] !=# l:got[l:i]
      call s:Check('indent of line ' . (l:i + 1), l:want[l:i], l:got[l:i])
    endif
  endfor
  call s:Check('line count after reindent', len(l:want), len(l:got))
  edit!
endfunction

function! s:FoldEnd(pattern) abort
  normal! zR
  call cursor(1, 1)
  let l:lnum = search(a:pattern)
  execute l:lnum . 'foldclose'
  return getline(foldclosedend(l:lnum))
endfunction

let g:vcl_fold = 1

call s:Open('fastly.vcl')
call s:Check('filetype', 'vcl', &filetype)
call s:Check('dialect', 'fastly', vcl#Dialect())
call s:Check('commentstring', '# %s', &commentstring)
call s:Group('word ', 'table', 'vclComment')
call s:Group('', 'C!', 'vclMacro')
call s:Group('', 'table', 'vclComment')
call s:Group('redirects ', 'STRING', 'vclType')
call s:Group('', '"/a//b"', 'vclString')
call s:Group('"192.0.2.0"/', '24', 'vclNumber')
call s:Group('backend ', 'F_Host_1', '')
call s:Group('', '.connect_timeout', 'vclProperty')
call s:Group('= ', '1.5s', 'vclNumber')
call s:Group('= ', 'always', 'vclConstant')
call s:Group('= ', '100ms', 'vclNumber')
call s:Group('= ', '50%', 'vclNumber')
call s:Group('director pool ', 'random', 'vclDirectorType')
call s:Group('', 'penaltybox', 'vclDeclaration')
call s:Group('', 'an open brace', 'vclBlockComment')
call s:Group('', 'sub', 'vclDeclaration')
call s:Group('sub ', 'vcl_recv', 'vclSubName')
call s:Group('', '#FASTLY recv', 'vclMacro')
call s:Group('declare ', 'local', 'vclLocal')
call s:Group('local ', 'var.count', 'vclVariable')
call s:Group('var.count ', 'INTEGER', 'vclType')
call s:Group('= ', '-1', 'vclNumber')
call s:Group('+= ', '0x1F', 'vclNumber')
call s:Group('restarts <', 'var.max', 'vclVariable')
call s:Group('!', 'req.http.Fastly-FF', 'vclVariable')
call s:Group('set ', 'req.backend', 'vclVariable')
call s:Group('', '"back\"', 'vclString')
call s:Group('= ', 'client.geo.country_code', 'vclVariable')
call s:Group('"', '%u{1F600}%20', 'vclEscape')
call s:Group('(', 'req.url.path', 'vclVariable')
call s:Group('', 'error', 'vclStatement')
call s:Group('601 ', 'table.lookup', 'vclFunction')
call s:Group('A = ', 'req.url.pathological', '')
call s:Group('', 'req.http.Cookie:session', 'vclVariable')
call s:Group('', 'digest.hash_sha256', 'vclFunction')
call s:Group('', 're.group.1', 'vclVariable')
call s:Group('= ', 'backend.F_Host_1.healthy', 'vclVariable')
call s:Group('', 'switch', 'vclConditional')
call s:Group('', 'default', 'vclConditional')
call s:Group('call ', 'custom_log', 'vclSubName')
call s:Group('return(', 'lookup', 'vclReturnAction')
call s:Group('<html><', 'body', 'htmlTagName')
call s:Group('', '{ "a": {"b": 1}, "c": "}" }', 'vclLongString')
call s:Group('} ', 'now', 'vclVariable')
call s:Check('fold method', 'syntax', &foldmethod)
call s:Check('sub fold ends at', '}', s:FoldEnd('^sub vcl_recv'))
call s:Check('heredoc fold ends at', '"JSON};', s:FoldEnd('{JSON"'))
call s:Reindent('^ \*\|^{ "a"\|^<')

call s:Open('varnish.vcl')
call s:Check('dialect', 'varnish', vcl#Dialect())
call s:Group('vcl ', '4.1', 'vclNumber')
call s:Group('', 'C{', 'vclInlineCDelimiter')
call s:Group('static ', 'int', 'cType')
call s:Group('', 'probe', 'vclDeclaration')
call s:Group('acl ', 'purge', '')
call s:Group('', 'new', 'vclStatement')
call s:Group('= ', 'directors.round_robin', 'vclFunction')
call s:Group('set ', 'req.backend_hint', 'vclVariable')
call s:Group('return (', 'purge', 'vclReturnAction')
call s:Group('', 'std.tolower', 'vclFunction')
call s:Group('', 'regsub', 'vclFunction')
call s:Group('return (', 'synth', 'vclReturnAction')
call s:Group('= ', '1w', 'vclNumber')
call s:Group('= ', '1.5h', 'vclNumber')
call s:Group('(', 'beresp.http.Content-Length', 'vclVariable')
call s:Group('', 'ban', 'vclStatement')
call s:Group('+ ', 'bereq.url', 'vclVariable')
call s:Group('{"<', 'b', 'htmlTagName')
call s:Group('', '"""a "quoted" word"""', 'vclLongString')
call s:Check('sub fold ends at', '}', s:FoldEnd('^sub vcl_recv'))
call s:Reindent('^  \(#\|static\)')

let g:vcl_dialect = 'fastly'
edit!
call s:Check('g:vcl_dialect overrides detection', 'fastly', vcl#Dialect())
let b:vcl_dialect = 'varnish'
call s:Check('b:vcl_dialect overrides g:vcl_dialect', 'varnish', vcl#Dialect())

set syntax=vcl
call s:Group('static ', 'int', 'cType')
let b:vcl_dialect = 'fastly'
set syntax=vcl
call s:Group('static ', 'int', '')

" Optional: files named in $VCL_TEST_FILES must not have runaway regions.
unlet g:vcl_dialect
for s:file in split($VCL_TEST_FILES, "\n")
  execute 'edit!' fnameescape(s:file)
  let s:bad = []
  for s:lnum in range(1, line('$'))
    if getline(s:lnum) =~# '^sub\s' && synIDattr(synID(s:lnum, 1, 1), 'name') !=# 'vclDeclaration'
      call add(s:bad, s:lnum)
    endif
  endfor
  call s:Check('no runaway in ' . fnamemodify(s:file, ':t'), [], s:bad)
endfor

call s:Check('no errors', '', v:errmsg)
call writefile(s:out, $VCL_TEST_OUT)
if s:failed
  cquit
endif
qall!
