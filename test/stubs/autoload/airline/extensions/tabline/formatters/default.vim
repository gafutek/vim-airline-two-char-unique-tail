" Minimal stub used only when vim-airline is not available (tests).
function! airline#extensions#tabline#formatters#default#wrap_name(bufnr, buffer_name) abort
  return a:buffer_name
endfunction
function! airline#extensions#tabline#formatters#default#format(bufnr, buffers) abort
  return fnamemodify(bufname(a:bufnr), ':t')
endfunction
