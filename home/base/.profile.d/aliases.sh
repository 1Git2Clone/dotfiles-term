if command -v lsd >/dev/null 2>&1; then
  alias ls='lsd --color=auto'
else
  alias ls='ls --color=auto'
fi

alias grep='grep --color=auto'
alias ..='cd ../'
alias ...='cd ../../'

# KITTY ONLY ALIAS:
alias img='kitten icat'
alias imgl='kitten icat --align left'

# Pipe a command to | clip. Without a local display (an ssh session) it is
# OSC 52: the terminal you are sitting at puts it on its own clipboard, through
# tmux too (set-clipboard on in .tmux.conf).
if [ "$XDG_SESSION_TYPE" = wayland ] && command -v wl-copy >/dev/null 2>&1; then
  alias clip='wl-copy'
elif [ "$XDG_SESSION_TYPE" = x11 ] && command -v xclip >/dev/null 2>&1; then
  alias clip='xclip -selection clipboard'
else
  clip() {
    printf '\033]52;c;%s\a' "$(base64 | tr -d '\n')"
  }
fi

alias ff='fastfetch'
alias py='python'

# Git aliases
alias gs='git status'
alias gll='git log --oneline --graph --decorate'

# URL encode/decode
urlencode() {
  python3 -c "import urllib.parse, getpass; print(urllib.parse.quote(getpass.getpass('Text to encode: ')), end='')"
}
urldecode() {
  python3 -c "import urllib.parse, getpass; print(urllib.parse.unquote(getpass.getpass('Text to decode: ')), end='')"
}
