" Vim syntax file
" Language:	VCL (Fastly and Varnish)
" URL:		https://github.com/spindi/vim-vcl

if exists('b:current_syntax')
  finish
endif

let s:cpo_save = &cpo
set cpo&vim

let s:fastly = vcl#Dialect() ==# 'fastly'

" Embedded languages. b:current_syntax must be unset before each include, or
" the included file stops early.
syn include @vclHTML syntax/html.vim
unlet! b:current_syntax
if !s:fastly
  syn include @vclC syntax/c.vim
  unlet! b:current_syntax
endif

" The included files may change these.
syn case match
syn spell default
syn sync clear
syn sync fromstart

" Treat "-" and "." as word characters, so that a dotted name such as
" req.url.path is one keyword and never matches in part.
syn iskeyword @,48-57,_,45,46

" Blocks. This comes first, so that {"long strings"} win over it.
syn region vclBlock start="{" end="}" transparent fold contains=TOP

" Operators and numbers
syn match vclOperator "[=!]=\|!\?\~\|[<>]=\?\|&&=\?\|||=\?\|!\|<<=\|>>="
syn match vclOperator "[-+*/%&|^]\?="
syn match vclNumber "\v<-?0x\x+>"
syn match vclNumber "\v<-?\d+%(\.\d+)?%(e-?\d+)?>\%?"
syn match vclNumber "\v<\d+%(\.\d+)?%(ms|[smhdwy])>"

" Declarations and statements shared by both dialects
syn keyword vclDeclaration acl backend import include
syn keyword vclDeclaration sub nextgroup=vclSubName skipwhite
syn keyword vclStatement set unset
syn keyword vclStatement call nextgroup=vclSubName skipwhite
syn keyword vclStatement return nextgroup=vclReturnParen skipwhite
syn keyword vclStatement synthetic nextgroup=vclHtmlString,vclSyntheticParen skipwhite skipempty
syn keyword vclConditional if else elseif elsif
syn keyword vclBoolean true false
syn match vclSubName "\<\h[-0-9A-Za-z_]*\>" contained
syn match vclReturnParen "(" contained nextgroup=vclReturnAction skipwhite skipempty
syn match vclSyntheticParen "(" contained nextgroup=vclHtmlString skipwhite skipempty

" Variables. Headers can have a subfield: req.http.Cookie:session
syn match vclVariable "\v<%(req|bereq|beresp|resp|obj|obj_stale|req_top|req0)\.http\.[-0-9A-Za-z_]+%(:[-0-9A-Za-z_]+)?\*?"

" Strings. VCL has no backslash escapes.
syn region vclString start=+"+ end=+"+ oneline contains=vclEscape,@Spell

if s:fastly
  runtime! syntax/vclfastly.vim

  syn keyword vclDeclaration table penaltybox ratecounter pragma
  syn keyword vclDeclaration director nextgroup=vclDirectorName skipwhite
  syn match vclDirectorName "\<\h[-0-9A-Za-z_]*\>" contained nextgroup=vclDirectorType skipwhite
  syn keyword vclDirectorType contained random fallback hash client chash shield

  syn keyword vclStatement add remove error esi log restart goto
  syn keyword vclStatement declare nextgroup=vclLocal skipwhite
  syn keyword vclStatement synthetic.base64
  syn keyword vclLocal contained local
  syn keyword vclConditional switch case break fallthrough
  syn match vclConditional "\<default\>\ze\s*:"
  syn keyword vclReturnAction contained deliver deliver_stale error fetch hash
	\ hit_for_pass lookup pass pipe restart upgrade

  syn keyword vclType ACL BACKEND BOOL FLOAT INTEGER IP REGEX RTIME STRING TIME
  syn keyword vclConstant always never
  syn match vclVariable "\<var\.[-0-9A-Za-z_.]\+"
  syn match vclVariable "\<re\.group\.\d\+\>"

  syn keyword vclProperty .always_use_host_header .between_bytes_timeout
	\ .bypass_local_route_table .connect_timeout .dynamic .fetch_timeout
	\ .first_byte_timeout .host .host_header .keepalive_time .max_connections
	\ .max_tls_version .min_tls_version .port .prefer_ipv6 .probe .share_key
	\ .ssl .ssl_cert_hostname .ssl_check_cert .ssl_ciphers .ssl_sni_hostname
  syn keyword vclProperty .dummy .expected_response .initial .interval
	\ .request .threshold .timeout .url .window
  syn keyword vclProperty .backend .id .is_ssl .key .quorum .retries .seed
	\ .shield .vnodes_per_node .weight

  syn match vclEscape "%\x\x\|%u\x\{4}\|%u{\x\+}" contained

  " {"text"}, or {END"text"END} with any delimiter
  syn region vclLongString start=+{\z(\w*\)"+ end=+"\z1}+ fold contains=@Spell
  syn region vclHtmlString matchgroup=vclHtmlDelimiter start=+{\z(\w*\)"\ze\_s*<+ end=+"\z1}+
	\ contained keepend fold contains=@vclHTML
else
  runtime! syntax/vclvarnish.vim

  syn keyword vclDeclaration probe vcl
  syn keyword vclStatement ban hash_data new
  syn keyword vclConditional elif
  syn keyword vclFunction regsub regsuball
  syn match vclFunction "\<\h\w*\%(\.\h\w*\)\+\ze\s*("
  syn keyword vclReturnAction contained abandon beresp deliver error fail fetch
	\ hash hit_for_pass lookup merge miss obj_stale ok pass pipe purge restart
	\ retry synth vcl

  " In Vinyl Cache, but not in the generated list
  syn keyword vclVariable beresp.esi_disable_xml_check beresp.esi_ignore_https
	\ beresp.esi_ignore_other_elements beresp.esi_remove_bom req0.method
	\ req0.proto req0.url resp.esi_include_onerror resp.storage

  " Removed from current Varnish, but still found in older files
  syn keyword vclStatement error remove rollback esi
  syn keyword vclVariable bereq.request beresp.backend.port beresp.cacheable
	\ beresp.response beresp.saintmode obj.lastuse obj.response req.backend
	\ req.backend.healthy req.request resp.response server.port

  syn keyword vclConstant none None
  syn keyword vclProperty .authority .between_bytes_timeout .connect_timeout
	\ .first_byte_timeout .host .host_header .max_connections .path .port
	\ .preamble .probe .proxy_header .via .wait_limit .wait_timeout
  syn keyword vclProperty .expect_close .expected_response .initial .interval
	\ .request .threshold .timeout .url .window

  syn region vclLongString start=+{"+ end=+"}+ fold contains=@Spell
  syn region vclLongString start=+"""+ end=+"""+ fold contains=@Spell
  syn region vclHtmlString matchgroup=vclHtmlDelimiter start=+{"\ze\_s*<+ end=+"}+
	\ contained keepend fold contains=@vclHTML
  syn region vclHtmlString matchgroup=vclHtmlDelimiter start=+"""\ze\_s*<+ end=+"""+
	\ contained keepend fold contains=@vclHTML

  syn region vclInlineC matchgroup=vclInlineCDelimiter start="\<C{" end="}C" keepend fold
	\ contains=@vclC
endif

" Comments come last, so that they win over operators.
syn keyword vclTodo contained TODO FIXME XXX NOTE
syn match vclComment "#.*" contains=vclTodo,@Spell
syn match vclComment "//.*" contains=vclTodo,@Spell
syn region vclBlockComment start="/\*" end="\*/" fold contains=vclTodo,@Spell

if s:fastly
  " Where Fastly inserts its own code, and markers in generated VCL
  syn match vclMacro "#FASTLY\s\+\w\+.*"
  syn match vclMacro "#--FASTLY\s.*"
  syn match vclMacro "^\s*[CW]!"
endif

hi def link vclBlockComment	vclComment
hi def link vclBoolean		Boolean
hi def link vclComment		Comment
hi def link vclConditional	Conditional
hi def link vclConstant		Constant
hi def link vclDeclaration	Statement
hi def link vclDirectorType	Type
hi def link vclEscape		SpecialChar
hi def link vclFunction		Function
hi def link vclHtmlDelimiter	vclString
hi def link vclHtmlString	vclString
hi def link vclInlineCDelimiter	PreProc
hi def link vclLocal		StorageClass
hi def link vclLongString	vclString
hi def link vclMacro		PreProc
hi def link vclNumber		Number
hi def link vclOperator		Operator
hi def link vclProperty		Identifier
hi def link vclReturnAction	Constant
hi def link vclStatement	Statement
hi def link vclString		String
hi def link vclSubName		Function
hi def link vclTodo		Todo
hi def link vclType		Type
hi def link vclVariable		Identifier

let b:current_syntax = 'vcl'

unlet s:fastly
let &cpo = s:cpo_save
unlet s:cpo_save
