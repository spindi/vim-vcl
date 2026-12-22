" Vim filetype plugin
" Language:	VCL (Fastly and Varnish)

if exists('b:did_ftplugin')
  finish
endif
let b:did_ftplugin = 1

let s:cpo_save = &cpo
set cpo&vim

setlocal commentstring=#\ %s
setlocal comments=s1:/*,mb:*,ex:*/,://,:#
setlocal formatoptions-=t formatoptions+=croql
let b:undo_ftplugin = 'setlocal commentstring< comments< formatoptions<'

if get(g:, 'vcl_recommended_style', 1)
  setlocal tabstop=4 softtabstop=4 shiftwidth=4
  let b:undo_ftplugin .= ' tabstop< softtabstop< shiftwidth<'
endif

if has('folding') && get(g:, 'vcl_fold', 0)
  setlocal foldmethod=syntax
  let b:undo_ftplugin .= ' foldmethod<'
endif

let &cpo = s:cpo_save
unlet s:cpo_save
