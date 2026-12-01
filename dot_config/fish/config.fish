# Synced via chezmoi -- keep this machine-agnostic.
# Anything tied to one machine (repo checkouts, PYTHONPATH, tokens) belongs in
# ~/.config/fish/config.local.fish, which is intentionally not managed here.

# ~/.local/bin holds claude and other user-installed binaries; on zsh this came
# from ~/.zshrc, which fish never reads.
for dir in $HOME/.local/bin $HOME/.cargo/bin
    if test -d $dir
        fish_add_path -g $dir
    end
end

# Docker Desktop CLI shims, appended to match ~/.zprofile's ordering.
if test -d $HOME/.docker/bin
    fish_add_path -g --append $HOME/.docker/bin
end

# Homebrew first. macOS path_helper appends /etc/paths.d/homebrew *after*
# /usr/bin, so without this the system Ruby 2.6 shadows brew's 3.3 and
# /usr/bin/bundle (Bundler 1.17.2) wins over the real one. zsh gets this from
# ~/.zprofile, which fish never reads.
for brewbin in /opt/homebrew/bin/brew /usr/local/bin/brew
    if test -x $brewbin
        $brewbin shellenv fish | source
        break
    end
end

# C++ toolchain. Homebrew's LLVM (clang 23) is the default compiler: it is
# keg-only, so put its bin dir at the front of PATH so `clang`, `clang++`,
# `clangd`, `clang-format` and `clang-tidy` all resolve there. Apple's older
# clang stays available as /usr/bin/clang++. --path matters: without it
# fish_add_path only edits fish_user_paths; --move keeps it at the front even
# if an earlier entry already contained it.
if set -q HOMEBREW_PREFIX; and test -d $HOMEBREW_PREFIX/opt/llvm/bin
    fish_add_path -g --path --move --prepend $HOMEBREW_PREFIX/opt/llvm/bin
end

# C++23 by default: ~/.config/clang/clang++.cfg adds -std=c++23 to every LLVM
# clang++ invocation (Homebrew builds clang with ~/.config/clang as its user
# config dir; Apple's clang ignores it). Config-file flags come first, so a
# project's own -std= or CMAKE_CXX_STANDARD still wins.
# CC/CXX are needed because PATH order alone does not reach build systems:
# CMake and make look for `c++`/`cc`, which LLVM does not ship, so they would
# silently fall back to Apple's /usr/bin/c++ (C++14 default). Presets,
# -DCMAKE_CXX_COMPILER and an explicit CXX= on the command line still win.
if set -q HOMEBREW_PREFIX; and test -x $HOMEBREW_PREFIX/opt/llvm/bin/clang++
    set -gx CC clang
    set -gx CXX clang++
end

# CMake defaults for ad-hoc `cmake -B build`: Ninja, and compile_commands.json
# so clangd can see every project. CMakePresets.json and -G still win.
if type -q ninja
    set -gx CMAKE_GENERATOR Ninja
end
set -gx CMAKE_EXPORT_COMPILE_COMMANDS ON

# vcpkg: the brew formula ships only the binary; the ports registry is a clone.
if test -d $HOME/.local/share/vcpkg
    set -gx VCPKG_ROOT $HOME/.local/share/vcpkg
end

# Stop conda touching the prompt at all -- CONDA_LEFT_PROMPT makes it wrap
# fish_prompt instead, which double-renders the env. fish_prompt shows
# $CONDA_DEFAULT_ENV itself.
set -gx CONDA_CHANGEPS1 false

# Left unguarded so `fish -c 'python ...'` in scripts still gets py15.
if test -x $HOME/miniconda3/bin/conda
    eval $HOME/miniconda3/bin/conda "shell.fish" "hook" | source
    if test -d $HOME/miniconda3/envs/py15
        conda activate py15
    end
end

# Rex puts the directory of its own `rex` CLI first on PATH and names it in
# REX_BIN_DIR; the brew, llvm and conda PATH changes above push it back,
# so put it back in front (https://www.superlogical.com/rex/docs/automate/cli#path).
if set -q REX_BIN_DIR; and test -d "$REX_BIN_DIR"
    fish_add_path -g --path --move --prepend $REX_BIN_DIR
end

# Interactive-only. Key bindings do nothing in a script, and (tty) evaluates to
# the literal string "not a tty" when stdin isn't a terminal -- which would hand
# gpg a bogus TTY path.
if status is-interactive
    fish_vi_key_bindings

    # `c++` is always Apple's driver (LLVM ships no such alias) and reads no
    # config file; expand it visibly so ad-hoc compiles still get C++23.
    abbr -a c++ 'c++ -std=c++23'

    # duogreen syntax and pager colours, matching nvim (lua/duogreen.lua) and
    # tmux: green for content, greys for structure, colour only for attention.
    # Each value is hex first with a named fallback for terminals without RGB.
    # Set here, not in conf.d (fisher owns that directory, see .chezmoiignore).
    # Globals shadow fish's built-in defaults and any universal leftovers.

    # Command line
    set -g fish_color_normal normal
    set -g fish_color_command 00ff00 green                # functions -> g0
    set -g fish_color_keyword --bold 00d400 green         # keywords  -> g1 bold
    set -g fish_color_param 00d400 green                  # main text -> g1
    set -g fish_color_quote 00a800 green                  # strings   -> g2
    set -g fish_color_option b0b0b0 brwhite               # operators -> gray4
    set -g fish_color_redirection b0b0b0 brwhite
    set -g fish_color_end b0b0b0 brwhite
    set -g fish_color_operator b0b0b0 brwhite
    set -g fish_color_escape 00ff00 green
    set -g fish_color_comment --italics 858585 brblack    # comments  -> gray3
    set -g fish_color_autosuggestion 5e5e5e brblack       # ghost text -> gray2
    set -g fish_color_valid_path --underline
    set -g fish_color_cancel 858585 brblack
    set -g fish_color_history_current --bold
    set -g fish_color_selection --background=262626 --background=brblack
    set -g fish_color_search_match 00ff00 green --background=003a00 --background=brblack
    set -g fish_color_match --bold e0c070 yellow          # matching bracket, like MatchParen

    # Attention only
    set -g fish_color_error e06c75 red
    set -g fish_color_status e06c75 red
    set -g fish_color_cwd_root e06c75 red
    set -g fish_color_host_remote e0c070 yellow           # you are somewhere else

    # Used by fish's default prompt pieces, kept on-palette
    set -g fish_color_cwd 00d400 green
    set -g fish_color_user 858585 brblack
    set -g fish_color_host 858585 brblack

    # Completion pager
    set -g fish_pager_color_prefix --bold 00ff00 green    # the matched part
    set -g fish_pager_color_completion 00d400 green
    set -g fish_pager_color_description 858585 brblack
    set -g fish_pager_color_progress b0b0b0 brwhite --background=1c1c1c --background=brblack
    set -g fish_pager_color_selected_background --background=262626 --background=brblack
    set -g fish_pager_color_selected_prefix --bold 00ff00 green
    set -g fish_pager_color_selected_completion --bold 00ff00 green
    set -g fish_pager_color_selected_description b0b0b0 brwhite
    set -g fish_pager_color_secondary_background
    set -g fish_pager_color_secondary_prefix
    set -g fish_pager_color_secondary_completion
    set -g fish_pager_color_secondary_description

    # Prompt settings; the prompt itself lives in functions/fish_prompt.fish.
    set -g fish_prompt_pwd_dir_length 0
    set -g __fish_git_prompt_showdirtystate 1
    set -g __fish_git_prompt_showuntrackedfiles 0
    set -g __fish_git_prompt_char_dirtystate '*'
    set -g __fish_git_prompt_char_stagedstate '+'
    set -g __fish_git_prompt_char_cleanstate ''
    set -g __fish_git_prompt_char_stateseparator ''

    set -gx GPG_TTY (tty)

    if type -q fzf_configure_bindings
        fzf_configure_bindings --directory=\cf --git_log=\cg --git_status=\cs --variables=\ce
    end
end

if test -f $__fish_config_dir/config.local.fish
    source $__fish_config_dir/config.local.fish
end

# Rex program activity. Commands that run 10 s or longer leave a done/error
# record on the pane (see functions/rex_status.fish): the tab shows a badge,
# the session picker flags it, and Rex can play a sound, so a build or test run
# in a tab you are not looking at announces itself. While a command runs the
# pane reports "working" and Rex shows a spinner on unfocused tabs; fish's own
# OSC 133 prompt marks clear that at the next prompt. Interactive programs are
# skipped, since quitting an editor is not a finished job. Extend the list in
# config.local.fish:  set -ga rex_status_ignore lazygit
if status is-interactive; and set -q REX_BLOCK
    set -g rex_status_min_ms 10000
    set -q rex_status_ignore
    or set -g rex_status_ignore nvim vim vi less more man ssh mosh tmux claude \
        codex fish zsh bash sh python python3 ipython node htop btop top fzf git

    function __rex_status_preexec --on-event fish_preexec
        set -l cmd (string trim -- $argv[1])
        contains -- (string split ' ' -- $cmd)[1] $rex_status_ignore; and return
        rex_status working $cmd
    end
    function __rex_status_postexec --on-event fish_postexec
        set -l last_status $status
        test $CMD_DURATION -ge $rex_status_min_ms; or return
        set -l cmd (string trim -- $argv[1])
        contains -- (string split ' ' -- $cmd)[1] $rex_status_ignore; and return
        set -l secs (math -s0 "$CMD_DURATION / 1000")
        if test $last_status -eq 0
            rex_status done "$cmd · {$secs}s"
        else
            rex_status error "$cmd · exit $last_status after {$secs}s"
        end
    end
end

# Auto-attach to tmux. Last, so config.local.fish can set NO_AUTO_TMUX first.
# Skipped inside tmux, in Rex (its own panes/tabs replace tmux), in
# editor-managed terminals, and in non-interactive shells.
# Escape hatch:  set -gx NO_AUTO_TMUX 1
if status is-interactive
    and not set -q TMUX
    and not set -q NO_AUTO_TMUX
    and not set -q REX_BLOCK
    and not set -q INSIDE_EMACS
    and not set -q CLAUDECODE
    and test "$TERM_PROGRAM" != vscode
    and test "$TERM_PROGRAM" != rex
    and test "$TERM" != dumb
    and type -q tmux
    tmux_autoattach
end
