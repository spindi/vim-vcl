" Helpers for VCL buffers.

" Return the dialect of the current buffer: 'fastly' or 'varnish'.
"
" b:vcl_dialect wins, then g:vcl_dialect. Otherwise a "vcl 4.1;" version line,
" which Varnish requires and Fastly does not use, selects Varnish.
function! vcl#Dialect() abort
  let l:choice = get(b:, 'vcl_dialect', get(g:, 'vcl_dialect', 'auto'))
  if l:choice ==# 'fastly' || l:choice ==# 'varnish'
    return l:choice
  endif
  for l:line in getline(1, 200)
    if l:line =~# '^\s*vcl\s\+\d\+\.\d\+\s*;'
      return 'varnish'
    endif
  endfor
  return 'fastly'
endfunction
