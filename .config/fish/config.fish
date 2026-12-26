# =============================================================================
# Fish Shell Interactive Session Configuration
# =============================================================================

if status is-interactive
    # Suppress the default Fish greeting
    set fish_greeting

    # Enable Starship prompt (with transient prompt) outside raw Linux TTYs
    function starship_transient_prompt_func
        starship module character
    end

    if test "$TERM" != "linux"
        starship init fish | source
        enable_transience
    end

    # Apply Quickshell-generated terminal color sequences if available
    if test -f ~/.local/state/quickshell/user/generated/terminal/sequences.txt
        cat ~/.local/state/quickshell/user/generated/terminal/sequences.txt
    end

    # Convenience aliases
    # Kitty requires explicit ANSI clear sequences to reset scrollback cleanly
    alias clear "printf '\033[2J\033[3J\033[1;1H'"
    alias q 'qs -c ii'

    if test "$TERM" != "linux"
        alias ls 'eza --icons=auto'
    end
    if test "$TERM" = "xterm-kitty"
        alias ssh 'kitten ssh'
    end

    fastfetch
end

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
if test -f /home/shourya/miniconda3/bin/conda
    eval /home/shourya/miniconda3/bin/conda "shell.fish" "hook" $argv | source
else
    if test -f "/home/shourya/miniconda3/etc/fish/conf.d/conda.fish"
        . "/home/shourya/miniconda3/etc/fish/conf.d/conda.fish"
    else
        set -x PATH "/home/shourya/miniconda3/bin" $PATH
    end
end
