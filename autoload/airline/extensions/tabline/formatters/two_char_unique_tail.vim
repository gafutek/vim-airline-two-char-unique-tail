" two_char_unique_tail.vim
"
" Standalone vim-airline tabline formatter.
" Derived from vim-airline tabline formatter code (MIT License).
"
" Optional Nerd Font icons are provided through:
"   lambdalisue/vim-nerdfont
"
" Enable icons in vimrc:
"   let g:airline_two_char_unique_tail_nerdfont = 1
"
" Disable icons:
"   let g:airline_two_char_unique_tail_nerdfont = 0
"
" The default is 0, so vim-nerdfont remains an optional dependency.
"
" Drive letter / UNC host display (Windows):
"   When buffers with the same file name live on different drives or
"   different UNC shares, the drive ("C:") or the UNC host/share
"   ("//server/share") is added at the head of the displayed name.
"   Enabled by default on Windows; to disable:
"   let g:airline_two_char_unique_tail_show_root = 0

scriptencoding utf-8

let s:skip_symbol = '…'
let s:path_component_length = 2


" ------------------------------------------------------------
" File name (tail) used for duplicate detection.
" Same as vim-airline unique_tail: strip trailing path separators
" first, so that directory buffers (e.g. "foo/") do not produce an
" empty tail and are not wrongly treated as duplicates.
" ------------------------------------------------------------
function! s:tail(name) abort
  return fnamemodify(a:name, ':s?[\\/]\+$??:t')
endfunction


" ------------------------------------------------------------
" Split a '/'-normalised absolute path into [root, rest].
"   'C:/a/b'              -> ['C:',              '/a/b']
"   '//server/share/a/b'  -> ['//server/share',  '/a/b']
"   '/home/a/b'           -> ['',                '/home/a/b']
" ------------------------------------------------------------
function! s:split_root(path) abort
  let l:m = matchlist(a:path, '^\(//[^/]\+/[^/]\+\)\(.*\)$')
  if empty(l:m)
    let l:m = matchlist(a:path, '^\([A-Za-z]:\)\(.*\)$')
  endif
  if empty(l:m)
    return ['', a:path]
  endif
  return [l:m[1], l:m[2]]
endfunction


" ------------------------------------------------------------
" Directory information of a buffer:
"   root   : drive or UNC host/share ('' when not applicable)
"   tokens : directory names, nearest directory first
" ------------------------------------------------------------
function! s:dir_info(name) abort
  let l:dir = substitute(fnamemodify(a:name, ':p:h'), '\\', '/', 'g')
  let l:root = ''

  if s:use_root()
    let [l:root, l:dir] = s:split_root(l:dir)
  endif

  return {
        \ 'root': l:root,
        \ 'tokens': reverse(split(l:dir, '/'))
        \ }
endfunction


function! s:use_root() abort
  return get(g:, 'airline_two_char_unique_tail_show_root', has('win32'))
endfunction


" ------------------------------------------------------------
" Optional Nerd Font icon
" ------------------------------------------------------------
function! s:add_nerdfont_icon(bufnr, display_name) abort
  if !get(g:, 'airline_two_char_unique_tail_nerdfont', 0)
    return a:display_name
  endif

  let l:path = bufname(a:bufnr)

  " Do not add an icon to unnamed or terminal buffers.
  if empty(l:path) || l:path =~# '^term://'
    return a:display_name
  endif

  " nerdfont#find() is an autoload function. Calling it directly
  " allows Vim to load autoload/nerdfont.vim when required.
  try
    let l:icon = nerdfont#find(l:path, 0)
  catch /^Vim\%((\a\+)\)\=:E117:/
    " vim-nerdfont is not installed or not available.
    return a:display_name
  endtry

  if empty(l:icon)
    return a:display_name
  endif

  return l:icon . ' ' . a:display_name
endfunction


" ------------------------------------------------------------
" Wrap the buffer name after adding the optional icon
" ------------------------------------------------------------
function! s:wrap_name(bufnr, display_name) abort
  let l:display_name = s:add_nerdfont_icon(
        \ a:bufnr,
        \ a:display_name
        \ )

  return airline#extensions#tabline#formatters#default#wrap_name(
        \ a:bufnr,
        \ l:display_name
        \ )
endfunction


" ------------------------------------------------------------
" Default formatting with 2-character path shortening
" ------------------------------------------------------------
function! s:default_format(bufnr, buffers) abort
  let l:fnametruncate =
        \ get(g:, 'airline#extensions#tabline#fnametruncate', 0)

  let l:fmod =
        \ get(g:, 'airline#extensions#tabline#fnamemod', ':~:.')

  let l:name = bufname(a:bufnr)

  if empty(l:name)
    let l:display_name = '[No Name]'

  elseif l:name =~# '^term://'
    " Preserve vim-airline terminal-buffer handling.
    let l:display_name =
          \ substitute(l:name, '\(term:\)//.*:\(.*\)', '\1 \2', '')

  else
    let l:display_name = fnamemodify(l:name, l:fmod)

    if get(g:, 'airline#extensions#tabline#fnamecollapse', 1)
      let l:display_name =
            \ pathshorten(l:display_name, s:path_component_length)
    endif

    if a:bufnr != bufnr('%')
          \ && l:fnametruncate
          \ && strchars(l:display_name) > l:fnametruncate

      let l:display_name =
            \ airline#util#strcharpart(
            \   l:display_name,
            \   0,
            \   l:fnametruncate
            \ )
    endif
  endif

  return s:wrap_name(a:bufnr, l:display_name)
endfunction


" ------------------------------------------------------------
" Buffer list used for duplicate detection.
"
" Depending on the vim-airline version / tabline settings, the
" 'buffers' argument may contain only the buffer being formatted.
" To always detect duplicate file names, merge the argument with
" all listed buffers.
" ------------------------------------------------------------
function! s:buffer_list(buffers) abort
  let l:list = map(getbufinfo({'buflisted': 1}), 'v:val.bufnr')
  for l:nr in a:buffers
    if index(l:list, l:nr) < 0
      call add(l:list, l:nr)
    endif
  endfor
  return l:list
endfunction


" ------------------------------------------------------------
" Main formatter
"
" Based on vim-airline unique_tail_improved.
" ------------------------------------------------------------

function! airline#extensions#tabline#formatters#two_char_unique_tail#format(
      \ bufnr,
      \ buffers
      \ ) abort

  let l:buffers = s:buffer_list(a:buffers)

  " No filename comparison is needed with one or fewer buffers.
  if len(l:buffers) <= 1
    return s:default_format(a:bufnr, a:buffers)
  endif

  let l:curbuf_tail = s:tail(bufname(a:bufnr))
  let l:cur_info = s:dir_info(bufname(a:bufnr))
  let l:root_differs = 0
  let l:do_deduplicate = 0
  let l:path_tokens = {}

  " ----------------------------------------------------------
  " Find other buffers having the same filename.
  " ----------------------------------------------------------

  for l:nr in l:buffers
    let l:name = bufname(l:nr)

    if !empty(l:name)
          \ && l:nr != a:bufnr
          \ && s:tail(l:name) ==# l:curbuf_tail

      let l:do_deduplicate = 1

      let l:info = s:dir_info(l:name)
      let l:tokens = l:info.tokens

      " Same file name on a different drive / UNC share?
      " The root already distinguishes such buffers, so their
      " directory names are not used for the comparison below.
      if l:info.root !=? l:cur_info.root
        let l:root_differs = 1
        continue
      endif

      let l:token_index = 0

      for l:token in l:tokens
        if l:token ==# ''
          continue
        endif

        if l:token ==# '.'
          break
        endif

        if !has_key(l:path_tokens, l:token_index)
          let l:path_tokens[l:token_index] = {}
        endif

        let l:path_tokens[l:token_index][l:token] = 1
        let l:token_index += 1
      endfor
    endif
  endfor


  " ----------------------------------------------------------
  " If the filename is already unique, use 2-character
  " path shortening.
  " ----------------------------------------------------------

  if !l:do_deduplicate
    return s:default_format(a:bufnr, a:buffers)
  endif


  " ----------------------------------------------------------
  " Every duplicate is on another drive / UNC share:
  " show  <root>/…/<parent directory>/<file name>
  " ----------------------------------------------------------

  if l:root_differs && !empty(l:cur_info.root) && empty(l:path_tokens)
    let l:parts = [l:curbuf_tail]

    if !empty(l:cur_info.tokens)
      call insert(l:parts, l:cur_info.tokens[0])

      if len(l:cur_info.tokens) > 1
        call insert(l:parts, s:skip_symbol)
      endif
    endif

    return s:wrap_name(
          \ a:bufnr,
          \ l:cur_info.root . '/' . join(l:parts, '/')
          \ )
  endif


  " ----------------------------------------------------------
  " Build path information used to distinguish duplicate names.
  " ----------------------------------------------------------

  let l:path = []
  let l:token_index = 0

  let l:current_tokens = l:cur_info.tokens

  for l:token in l:current_tokens
    if l:token ==# '.'
      break
    endif

    let l:duplicated = 0
    let l:uniq = 1
    let l:single = 1

    if has_key(l:path_tokens, l:token_index)
      let l:duplicated = 1

      if len(keys(l:path_tokens[l:token_index])) > 1
        let l:single = 0
      endif

      if has_key(l:path_tokens[l:token_index], l:token)
        let l:uniq = 0
      endif
    endif

    call insert(l:path, {
          \ 'token': l:token,
          \ 'duplicated': l:duplicated,
          \ 'uniq': l:uniq,
          \ 'single': l:single
          \ })

    let l:token_index += 1
  endfor


  " ----------------------------------------------------------
  " Construct the shortest unique buffer name.
  " ----------------------------------------------------------

  let l:buf_name = [l:curbuf_tail]
  let l:has_uniq = 0
  let l:has_skipped = 0

  for l:token_info in reverse(l:path)

    if !l:token_info.duplicated && len(l:buf_name) > 1
      call insert(l:buf_name, s:skip_symbol)
      let l:has_skipped = 0
      break
    endif

    if l:has_uniq
      call insert(l:buf_name, s:skip_symbol)
      let l:has_skipped = 0
      break
    endif

    if !l:token_info.uniq && l:token_info.single
      let l:has_skipped = 1

    else
      if l:has_skipped
        call insert(l:buf_name, s:skip_symbol)
        let l:has_skipped = 0
      endif

      call insert(l:buf_name, l:token_info.token)
    endif

    if l:token_info.uniq
      let l:has_uniq = 1
    endif
  endfor

  if l:has_skipped
    call insert(l:buf_name, s:skip_symbol)
  endif

  let l:display_name = join(l:buf_name, '/')

  " Keep the drive letter / UNC host when the duplicates are on
  " different drives or shares.
  if l:root_differs && !empty(l:cur_info.root)
    let l:display_name = l:cur_info.root . '/' . l:display_name
  endif

  return s:wrap_name(a:bufnr, l:display_name)
endfunction
