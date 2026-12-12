" Minimal stub used only when vim-airline is not available (tests).
function! airline#util#strcharpart(str, start, len) abort
  return strcharpart(a:str, a:start, a:len)
endfunction
