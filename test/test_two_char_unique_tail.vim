" test_two_char_unique_tail.vim
"
" Standalone regression tests for the two_char_unique_tail formatter.
" Works without vim-airline installed (stubs in test/stubs are used).
"
" Run (see run_tests.bat / run_tests.sh):
"   vim -u NONE -i NONE -N -es -S test_two_char_unique_tail.vim
"
" Environment variables (optional):
"   TCUT_RESULT       result file path (default: <this dir>/result.txt)
"   TCUT_AIRLINE_DIR  real vim-airline directory (default: use stubs)
"   TCUT_OTHER_DRIVE  e.g. "X:"  -> enables the different-drive tests
"   TCUT_UNC_ROOT     e.g. "\\localhost\C$\path\to\dir" -> enables the UNC tests
set nocompatible
set encoding=utf-8
scriptencoding utf-8

let s:here = expand('<sfile>:p:h')
let s:repo = fnamemodify(s:here, ':h')
execute 'set runtimepath^=' . fnameescape(s:repo)

let s:result_file = empty($TCUT_RESULT) ? s:here . '/result.txt' : $TCUT_RESULT
let s:log = []
let s:fail = 0
let s:pass = 0

" ---- vim-airline: use the real one if TCUT_AIRLINE_DIR is set,
"      otherwise use the minimal stubs in test/stubs ----
if !empty($TCUT_AIRLINE_DIR)
  execute 'set runtimepath^=' . fnameescape($TCUT_AIRLINE_DIR)
else
  execute 'set runtimepath^=' . fnameescape(s:here . '/stubs')
endif

let s:sep = has('win32') ? '\' : '/'

function! s:log(msg) abort
  call add(s:log, a:msg)
endfunction

function! s:mkfile(path) abort
  call mkdir(fnamemodify(a:path, ':h'), 'p')
  call writefile([''], a:path)
endfunction

function! s:fmt(nr, nrs) abort
  return airline#extensions#tabline#formatters#two_char_unique_tail#format(a:nr, a:nrs)
endfunction

" Open the given paths as buffers; return their buffer numbers.
function! s:open(paths) abort
  silent! %bwipeout!
  let l:nrs = []
  for l:p in a:paths
    execute 'badd ' . fnameescape(l:p)
    call add(l:nrs, bufnr(l:p))
  endfor
  return l:nrs
endfunction

" Normalise separators to '/' so that expected values are the same
" on Windows and Linux.
function! s:norm(s) abort
  return substitute(a:s, '\\', '/', 'g')
endfunction

function! s:check(title, got, expected) abort
  if a:got ==# a:expected
    let s:pass += 1
    call s:log('PASS  ' . a:title . '  => ' . a:got)
  else
    let s:fail += 1
    call s:log('FAIL  ' . a:title)
    call s:log('        got      : ' . a:got)
    call s:log('        expected : ' . a:expected)
  endif
endfunction

" Regex check (value is shown in the log either way).
function! s:check_re(title, got, pattern) abort
  if a:got =~# a:pattern
    let s:pass += 1
    call s:log('PASS  ' . a:title . '  => ' . a:got)
  else
    let s:fail += 1
    call s:log('FAIL  ' . a:title)
    call s:log('        got      : ' . a:got)
    call s:log('        pattern  : ' . a:pattern)
  endif
endfunction

function! s:check_group(title, paths, expected) abort
  let l:nrs = s:open(a:paths)
  for l:i in range(len(l:nrs))
    let l:got = s:norm(s:fmt(l:nrs[l:i], l:nrs))
    call s:check(a:title . ' [' . l:i . ']', l:got, a:expected[l:i])
  endfor
endfunction

" Format every buffer of a group and return the normalised results.
function! s:format_all(paths) abort
  let l:nrs = s:open(a:paths)
  let l:res = []
  for l:i in range(len(l:nrs))
    call add(l:res, s:norm(s:fmt(l:nrs[l:i], l:nrs)))
  endfor
  return l:res
endfunction

" ------------------------------------------------------------
" Fixture
" ------------------------------------------------------------
let s:root = fnamemodify(tempname(), ':h') . s:sep . 'tcut_' . getpid()
call mkdir(s:root, 'p')
execute 'cd ' . fnameescape(s:root)

let s:f = {}
function! s:f.make(rel) abort dict
  let l:p = s:root . s:sep . join(split(a:rel, '/'), s:sep)
  call s:mkfile(l:p)
  return l:p
endfunction

" ------------------------------------------------------------
" T1: unique names -> only 2-char path shortening, no dedup
" ------------------------------------------------------------
let s:a = s:f.make('proj/alpha/one.v')
let s:b = s:f.make('proj/beta/two.v')
call s:check_group('T1 unique names',
      \ [s:a, s:b],
      \ ['pr/al/one.v', 'pr/be/two.v'])

" ------------------------------------------------------------
" T2: two same file names in different directories
"     (unique_tail_improved style: "…/" marks omitted upper dirs)
" ------------------------------------------------------------
let s:a = s:f.make('src/foo.v')
let s:b = s:f.make('test/foo.v')
call s:check_group('T2 two dupes',
      \ [s:a, s:b],
      \ ['…/src/foo.v', '…/test/foo.v'])

" ------------------------------------------------------------
" T3: three or more files with the same name
" ------------------------------------------------------------
let s:a = s:f.make('t3/a/foo.v')
let s:b = s:f.make('t3/b/foo.v')
let s:c = s:f.make('t3/c/foo.v')
call s:check_group('T3 three dupes',
      \ [s:a, s:b, s:c],
      \ ['…/a/foo.v', '…/b/foo.v', '…/c/foo.v'])

" ------------------------------------------------------------
" T4: same parent directory name, different grandparent
" ------------------------------------------------------------
let s:a = s:f.make('t4/x/lib/bar.v')
let s:b = s:f.make('t4/y/lib/bar.v')
call s:check_group('T4 same parent dir name',
      \ [s:a, s:b],
      \ ['…/x/…/bar.v', '…/y/…/bar.v'])

" ------------------------------------------------------------
" T5: one path is deeper than the other
" ------------------------------------------------------------
let s:a = s:f.make('t5/baz.v')
let s:b = s:f.make('t5/deep/er/baz.v')
call s:check_group('T5 different depth',
      \ [s:a, s:b],
      \ ['…/t5/baz.v', '…/er/baz.v'])

" ------------------------------------------------------------
" T6: dupes + an unrelated buffer must not disturb results
" ------------------------------------------------------------
let s:a = s:f.make('t6/src/foo.v')
let s:b = s:f.make('t6/test/foo.v')
let s:c = s:f.make('t6/other/unique.v')
call s:check_group('T6 dupes + unrelated',
      \ [s:a, s:b, s:c],
      \ ['…/src/foo.v', '…/test/foo.v', 't6/ot/unique.v'])

" ------------------------------------------------------------
" T7: directory buffers (trailing separator) must NOT be treated
"     as duplicates of each other (empty-tail regression)
" ------------------------------------------------------------
call mkdir(s:root . s:sep . 'd1', 'p')
call mkdir(s:root . s:sep . 'd2', 'p')
let s:nrs = s:open(['d1' . s:sep, 'd2' . s:sep])
for s:i in range(2)
  let s:r = s:fmt(s:nrs[s:i], s:nrs)
  call s:check('T7 directory buffer [' . s:i . '] has no dedup marker',
        \ string(s:r =~# '…'), '0')
endfor

" ------------------------------------------------------------
" T8: terminal buffer name (Neovim style) is reduced to "term: cmd"
" ------------------------------------------------------------
if has('win32')
  call s:log('SKIP  T8 terminal buffer name (Neovim-only name format; run on WSL/Linux or Neovim)')
else
  let s:a = s:f.make('t8/one.v')
  call s:check_group('T8 terminal buffer',
        \ ['term://~/work//12345:bash', s:a],
        \ ['term: bash', 't8/one.v'])
endif

" ------------------------------------------------------------
" T9: No Name buffer
" ------------------------------------------------------------
silent! %bwipeout!
let s:nr = bufnr('%')
let s:nr = s:nr > 0 ? s:nr : bufnr('')
let s:nm = s:fmt(s:nr, [s:nr])
call s:check('T9 no name', s:nm, '[No Name]')
silent! %bwipeout!

" ------------------------------------------------------------
" T10: case differences (documented behaviour: case-SENSITIVE
"      comparison, identical to upstream unique_tail)
" ------------------------------------------------------------
let s:a = s:f.make('t10/src/Case.v')
let s:b = s:f.make('t10/test/case.v')
call s:check_group('T10 case differs (not a duplicate)',
      \ [s:a, s:b],
      \ ['t1/sr/Case.v', 't1/te/case.v'])

" ------------------------------------------------------------
" T11: same file opened with different path notation
"      (relative vs absolute) -> Vim merges these into ONE buffer
" ------------------------------------------------------------
let s:a = s:f.make('t11/dup/same.v')
silent! %bwipeout!
execute 'badd ' . fnameescape(s:a)
execute 'badd ' . fnameescape('t11' . s:sep . 'dup' . s:sep . 'same.v')
let s:l = filter(range(1, bufnr('$')), 'bufexists(v:val) && !empty(bufname(v:val))')
call s:check('T11 relative/absolute -> single buffer',
      \ string(len(s:l)), '1')

" ------------------------------------------------------------
" Windows-only checks
"   Drive letter / UNC host-share display
"   (g:airline_two_char_unique_tail_show_root, default on in Windows)
" ------------------------------------------------------------
if has('win32')
  " T12: backslash/slash mixed notation of the same names
  let s:a = s:f.make('t12/src/foo.v')
  let s:b = s:f.make('t12/test/foo.v')
  call s:check_group('T12 mixed separators',
        \ [substitute(s:a, '\\', '/', 'g'), s:b],
        \ ['…/src/foo.v', '…/test/foo.v'])

  " T12b: same drive only -> no drive letter is added
  let s:r = s:format_all([s:f.make('t12b/src/foo.v'), s:f.make('t12b/test/foo.v')])
  call s:check_re('T12b same drive: no drive prefix [0]', s:r[0], '^…/src/foo\.v$')
  call s:check_re('T12b same drive: no drive prefix [1]', s:r[1], '^…/test/foo\.v$')

  " ---- T13: different drive letters (needs TCUT_OTHER_DRIVE, e.g. X: via subst)
  if !empty($TCUT_OTHER_DRIVE) && isdirectory($TCUT_OTHER_DRIVE . '\')
    let s:od = $TCUT_OTHER_DRIVE

    " T13: one file per drive
    let s:a = s:f.make('t13/foo.v')
    let s:other = s:od . '\t13\foo.v'
    call s:mkfile(s:other)
    let s:r = s:format_all([s:a, s:other])
    call s:check_re('T13 local keeps drive letter',
          \ s:r[0], '^[A-Za-z]:/…/t13/foo\.v$')
    call s:check('T13 other drive keeps ' . s:od,
          \ s:r[1], s:norm(s:od) . '/t13/foo.v')

    " T13b: same drive twice + one on another drive (3 buffers)
    let s:a1 = s:f.make('t13b/a/foo.v')
    let s:a2 = s:f.make('t13b/b/foo.v')
    let s:o1 = s:od . '\t13b\a\foo.v'
    call s:mkfile(s:o1)
    let s:r = s:format_all([s:a1, s:a2, s:o1])
    call s:check_re('T13b local a: drive + unique dir',
          \ s:r[0], '^[A-Za-z]:/…/a/foo\.v$')
    call s:check_re('T13b local b: drive + unique dir',
          \ s:r[1], '^[A-Za-z]:/…/b/foo\.v$')
    call s:check_re('T13b other drive: drive + parent dir',
          \ s:r[2], '^' . s:norm(s:od) . '/…/a/foo\.v$')

    " T13c: drive letter case must not matter
    let s:lower = tolower(s:od)
    let s:r = s:format_all([s:od . '\t13\foo.v', s:lower . '\t13\foo.v'])
    call s:log('INFO  T13c same drive, different letter case => ' . s:r[0] . ' | ' . s:r[1])

    " T13d: unique file names on different drives: no special handling
    let s:u1 = s:f.make('t13d/one.v')
    let s:u2 = s:od . '\t13d\two.v'
    call s:mkfile(s:u2)
    let s:r = s:format_all([s:u1, s:u2])
    " (default 2-char shortening only; no dedup marker, no extra drive prefix)
    call s:check('T13d unique names: no dedup marker [0]', string(s:r[0] =~# '…'), '0')
    call s:check('T13d unique names: no dedup marker [1]', string(s:r[1] =~# '…'), '0')
  else
    call s:log('SKIP  T13 different drive (set TCUT_OTHER_DRIVE=X:)')
  endif

  " ---- T14: UNC path (needs TCUT_UNC_ROOT)
  if !empty($TCUT_UNC_ROOT) && isdirectory($TCUT_UNC_ROOT)
    " T14: local + UNC with the same file name
    let s:a = s:f.make('t14/foo.v')
    let s:unc = $TCUT_UNC_ROOT . '\t14u\foo.v'
    call s:mkfile(s:unc)
    let s:r = s:format_all([s:a, s:unc])
    call s:check_re('T14 local keeps drive letter',
          \ s:r[0], '^[A-Za-z]:/…/t14/foo\.v$')
    call s:check_re('T14 UNC keeps //host/share',
          \ s:r[1], '^//[^/]\+/[^/]\+/…/t14u/foo\.v$')

    " T14b: two UNC files in the same share -> no UNC prefix, dedup by dir
    let s:u1 = $TCUT_UNC_ROOT . '\t14b\x\foo.v'
    let s:u2 = $TCUT_UNC_ROOT . '\t14b\y\foo.v'
    call s:mkfile(s:u1)
    call s:mkfile(s:u2)
    let s:r = s:format_all([s:u1, s:u2])
    call s:check_re('T14b same share: no UNC prefix [0]', s:r[0], '^…/x/foo\.v$')
    call s:check_re('T14b same share: no UNC prefix [1]', s:r[1], '^…/y/foo\.v$')
  else
    call s:log('SKIP  T14 UNC path (set TCUT_UNC_ROOT=\\localhost\C$\...)')
  endif

  " ---- T15: the option can switch the feature off
  if !empty($TCUT_OTHER_DRIVE) && isdirectory($TCUT_OTHER_DRIVE . '\')
    let g:airline_two_char_unique_tail_show_root = 0
    let s:r = s:format_all([s:f.make('t13/foo.v'), $TCUT_OTHER_DRIVE . '\t13\foo.v'])
    " Previous behaviour: directory names only, no extra root prefix
    call s:check_re('T15 show_root=0: old style, local [0]', s:r[0], '^…/.*/…/foo\.v$')
    call s:check('T15 show_root=0: old style, other drive [1]',
          \ s:r[1], s:norm($TCUT_OTHER_DRIVE) . '/…/foo.v')
    unlet g:airline_two_char_unique_tail_show_root
  endif
endif

" ------------------------------------------------------------
" Finish
" ------------------------------------------------------------
call s:log('')
call s:log(printf('RESULT: %d passed, %d failed  (%s, Vim %d.%d)',
      \ s:pass, s:fail, has('win32') ? 'Windows' : 'Unix', v:version / 100, v:version % 100))

call writefile(s:log, s:result_file)
silent! execute 'cd ' . fnameescape(s:here)
call delete(s:root, 'rf')
if s:fail > 0
  cquit 1
else
  qall!
endif
