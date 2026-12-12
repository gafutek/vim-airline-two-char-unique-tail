# two_char_unique_tail (vim-airline tabline formatter)

## Install
Copy `autoload/airline/extensions/tabline/formatters/two_char_unique_tail.vim` into your runtimepath
(Windows: `%USERPROFILE%\vimfiles\autoload\airline\extensions\tabline\formatters\`,
 Linux/WSL: `~/.vim/autoload/airline/extensions/tabline/formatters/`) and add to vimrc:

    let g:airline#extensions#tabline#formatter = 'two_char_unique_tail'
    let g:airline_two_char_unique_tail_nerdfont = 0     " 1 = icons via vim-nerdfont
    let g:airline_two_char_unique_tail_show_root = 1    " drive / UNC host display (default: 1 on Windows, 0 elsewhere)

## Tests
Windows : `test\run_tests.bat`   (console vim.exe; set VIM_EXE if not in PATH)
Linux/WSL: `test/run_tests.sh`
Result  : `test/result.txt` (exit code 0 = all passed)
Real vim-airline instead of stubs: set `TCUT_AIRLINE_DIR`.
