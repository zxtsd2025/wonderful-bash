#!/usr/bin/env bash
# wonderful-bash — Bash Pretty Prompt
# Install / reconfigure / uninstall, with zh/en UI.
#
#   ./install.sh              # interactive selection
#   ./install.sh -y           # reuse saved choices (defaults if none)
#   ./install.sh --uninstall  # uninstall
#
# Only bash and git are needed (the git segment can be disabled).
# The generated file does not depend on this script.

set -u

WB_VERSION='1.2.2'
WB_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/wonderful-bash"
PROMPT_FILE="${WB_DIR}/prompt.sh"
CHOICES_FILE="${WB_DIR}/choices"
BASHRC="${WB_BASHRC:-$HOME/.bashrc}"

MARK_BEGIN='# >>> wonderful-bash prompt >>>'
MARK_END='# <<< wonderful-bash prompt <<<'

# ---------------------------------------------------------------- colors
if [ -t 1 ]; then
    C_B=$'\e[1m'; C_D=$'\e[2m'; C_R=$'\e[0m'
    C_C=$'\e[36m'; C_G=$'\e[32m'; C_Y=$'\e[33m'; C_E=$'\e[31m'
else
    C_B=''; C_D=''; C_R=''; C_C=''; C_G=''; C_Y=''; C_E=''
fi

say()  { printf '%s\n' "$*"; }
head2() { printf '\n%s%s%s\n' "$C_C" "$*" "$C_R"; }
ok()   { printf '%s✓%s %s\n' "$C_G" "$C_R" "$*"; }
warn() { printf '%s!%s %s\n' "$C_Y" "$C_R" "$*" >&2; }
die()  { printf '%s✗%s %s\n' "$C_E" "$C_R" "$*" >&2; exit 1; }

# ---------------------------------------------------------------- language
# UI language: zh | en.
# Priority: WB_LANG > --lang > LC_ALL/LC_MESSAGES/LANG (zh* => zh, else en).
normalize_lang() {
    case $1 in
        zh|zh_*|zh-*|*_CN|*_CN.*|*_TW|*_TW.*|*_HK|*_HK.*|*_SG|*_SG.*|chinese|Chinese|中文)
            printf '%s' zh ;;
        en|en_*|en-*|C|C.*|POSIX|english|English)
            printf '%s' en ;;
        *)
            return 1 ;;
    esac
}

detect_lang() {
    local loc=${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}
    if [ -n "$loc" ] && normalize_lang "$loc" >/dev/null 2>&1; then
        normalize_lang "$loc"
    else
        printf '%s' en
    fi
}

UI_LANG=''
if [ -n "${WB_LANG-}" ] && UI_LANG=$(normalize_lang "$WB_LANG" 2>/dev/null); then
    :
else
    UI_LANG=$(detect_lang)
fi

# msg KEY [args...] — translated message, printed through printf.
msg() {
    local key=$1
    shift
    local fmt
    case "$UI_LANG:$key" in
        # ---- errors
        zh:err_unknown_arg)   fmt='未知参数: %s（用 --help 查看用法）' ;;
        en:err_unknown_arg)   fmt='Unknown argument: %s (see --help)' ;;
        zh:err_arg_needed)    fmt='%s 需要一个参数' ;;
        en:err_arg_needed)    fmt='%s requires an argument' ;;
        zh:err_bad_lang)      fmt='不支持的语言: %s（可用: zh, en）' ;;
        en:err_bad_lang)      fmt='Unsupported language: %s (available: zh, en)' ;;
        zh:err_mktemp)        fmt='mktemp 失败' ;;
        en:err_mktemp)        fmt='mktemp failed' ;;
        zh:err_mkdir)         fmt='无法创建 %s' ;;
        en:err_mkdir)         fmt='Cannot create %s' ;;
        zh:err_generate)      fmt='生成 prompt.sh 失败' ;;
        en:err_generate)      fmt='Failed to generate prompt.sh' ;;
        zh:err_syntax)        fmt='生成的脚本语法有误（这是 bug，请反馈）' ;;
        en:err_syntax)        fmt='Generated script has a syntax error (this is a bug, please report it)' ;;
        zh:err_write)         fmt='写入 %s 失败' ;;
        en:err_write)         fmt='Failed to write %s' ;;
        zh:err_bad_dir)       fmt='配置目录路径异常（%s），拒绝删除' ;;
        en:err_bad_dir)       fmt='Suspicious config dir path (%s), refusing to delete' ;;
        zh:err_no_bash)       fmt='找不到 bash' ;;
        en:err_no_bash)       fmt='bash not found' ;;
        zh:err_not_bash)      fmt='请用 bash 运行本脚本' ;;
        en:err_not_bash)      fmt='Please run this script with bash' ;;

        # ---- interactive prompts
        zh:p_choose)    fmt='选择 [1-%d，回车=默认]: ' ;;
        en:p_choose)    fmt='Choose [1-%d, Enter=default]: ' ;;
        zh:p_invalid)   fmt='  无效输入，请重试' ;;
        en:p_invalid)   fmt='  Invalid input, try again' ;;
        zh:p_input)     fmt='输入 [回车=%s]: ' ;;
        en:p_input)     fmt='Input [Enter=%s]: ' ;;
        zh:lbl_default) fmt='(默认)' ;;
        en:lbl_default) fmt='(default)' ;;

        # ---- headings
        zh:t_header)     fmt='wonderful-bash — Bash Pretty Prompt v%s' ;;
        en:t_header)     fmt='wonderful-bash - Bash Pretty Prompt v%s' ;;
        zh:t_installdir) fmt='安装目录: %s' ;;
        en:t_installdir) fmt='Install dir: %s' ;;
        zh:t_rcfile)     fmt='Rc 文件  : %s' ;;
        en:t_rcfile)     fmt='Rc file    : %s' ;;
        zh:t_summary)    fmt='配置摘要' ;;
        en:t_summary)    fmt='Configuration summary' ;;
        zh:t_preview)    fmt='预览' ;;
        en:t_preview)    fmt='Preview' ;;

        # ---- question titles
        zh:t_logo)      fmt='发行版 logo' ;;
        en:t_logo)      fmt='Distro logo' ;;
        zh:t_corners)   fmt='端点样式' ;;
        en:t_corners)   fmt='Segment corners' ;;
        zh:t_git)       fmt='Git 状态' ;;
        en:t_git)       fmt='Git status' ;;
        zh:t_time)      fmt='时间显示' ;;
        en:t_time)      fmt='Time format' ;;
        zh:t_layout)    fmt='布局' ;;
        en:t_layout)    fmt='Layout' ;;
        zh:t_status)    fmt='退出码' ;;
        en:t_status)    fmt='Exit status' ;;
        zh:t_distro_id) fmt='发行版 ID（arch / ubuntu / fedora / debian / manjaro / nixos / opensuse-tumbleweed / gentoo / void ...）' ;;
        en:t_distro_id) fmt='Distro ID (arch / ubuntu / fedora / debian / manjaro / nixos / opensuse-tumbleweed / gentoo / void ...)' ;;

        # ---- option labels: logo
        zh:o_auto)      fmt='自动识别发行版' ;;
        en:o_auto)      fmt='Detect automatically' ;;
        zh:o_off)       fmt='关闭' ;;
        en:o_off)       fmt='Off' ;;
        zh:o_manual)    fmt='手动指定发行版' ;;
        en:o_manual)    fmt='Specify manually' ;;

        # ---- option labels: corners
        zh:o_c_round)       fmt='全部圆角' ;;
        en:o_c_round)       fmt='Rounded on both sides' ;;
        zh:o_c_round_right) fmt='后圆角（左侧平直、右侧圆）' ;;
        en:o_c_round_right) fmt='Round right only (flat left)' ;;
        zh:o_c_square)      fmt='全部尖角（直角底色块）' ;;
        en:o_c_square)      fmt='Square on both sides' ;;
        zh:o_c_round_left)  fmt='后尖角（左侧圆、右侧平直）' ;;
        en:o_c_round_left)  fmt='Round left only (flat right)' ;;
        zh:o_c_plain)       fmt='没有特殊角（纯文字，无底色块）' ;;
        en:o_c_plain)       fmt='No corners (plain text, no background)' ;;

        # ---- option labels: git
        zh:o_git_on)    fmt='显示（分支 + 干净/脏 圆点）' ;;
        en:o_git_on)    fmt='Show (branch + clean/dirty dot)' ;;
        zh:o_git_off)   fmt='不显示' ;;
        en:o_git_off)   fmt='Hide' ;;

        # ---- option labels: time
        zh:o_t_off)      fmt='关闭' ;;
        en:o_t_off)      fmt='Off' ;;
        zh:o_t_hm)       fmt='24 小时 HH:MM' ;;
        en:o_t_hm)       fmt='24-hour HH:MM' ;;
        zh:o_t_hms)      fmt='24 小时 HH:MM:SS' ;;
        en:o_t_hms)      fmt='24-hour HH:MM:SS' ;;
        zh:o_t_datetime) fmt='日期 + 时间 MM-DD HH:MM' ;;
        en:o_t_datetime) fmt='Date + time MM-DD HH:MM' ;;
        zh:o_t_ampm)     fmt='12 小时制 am/pm' ;;
        en:o_t_ampm)     fmt='12-hour am/pm' ;;

        # ---- option labels: layout
        zh:o_l_compact) fmt='紧凑（所有内容一行）' ;;
        en:o_l_compact) fmt='Compact (single line)' ;;
        zh:o_l_loose)   fmt='宽松（信息行、空行、提示符行）' ;;
        en:o_l_loose)   fmt='Loose (info line, blank line, prompt)' ;;

        # ---- option labels: exit status
        zh:o_status_on)  fmt='显示（成功 ✓，失败红色退出码）' ;;
        en:o_status_on)  fmt='Show (✓ on success, red code on failure)' ;;
        zh:o_status_off) fmt='不显示' ;;
        en:o_status_off) fmt='Hide' ;;

        # ---- progress / results
        zh:b_confirm)       fmt='写入 %s 并注册到 %s ? [Y/n] ' ;;
        en:b_confirm)       fmt='Write %s and register in %s? [Y/n] ' ;;
        zh:t_cancelled)     fmt='已取消。' ;;
        en:t_cancelled)     fmt='Cancelled.' ;;
        zh:ok_written)      fmt='已写入 %s' ;;
        en:ok_written)      fmt='Wrote %s' ;;
        zh:ok_registered)   fmt='已在 %s 注册（原文件备份为 %s）' ;;
        en:ok_registered)   fmt='Registered in %s (backup: %s)' ;;
        zh:ok_removed_rc)   fmt='已从 %s 移除注册' ;;
        en:ok_removed_rc)   fmt='Removed registration from %s' ;;
        zh:ok_removed_dir)  fmt='已删除 %s' ;;
        en:ok_removed_dir)  fmt='Removed %s' ;;
        zh:warn_no_preview) fmt='当前 bash 版本过低，跳过预览' ;;
        en:warn_no_preview) fmt='bash is too old, skipping preview' ;;
        zh:t_reopen)        fmt='重新打开终端，或执行：source %s' ;;
        en:t_reopen)        fmt='Open a new terminal, or run: source %s' ;;
        zh:t_change)        fmt='换选项：再运行一次 %s，或直接改 %s 后 %s -y' ;;
        en:t_change)        fmt='Change options: rerun %s, or edit %s and rerun %s -y' ;;
        zh:t_uninstall)     fmt='卸载  ：%s --uninstall' ;;
        en:t_uninstall)     fmt='Uninstall : %s --uninstall' ;;

        *)
            fmt="?$key?" ;;
    esac
    # shellcheck disable=SC2059
    printf "$fmt" "$@"
}

# ---------------------------------------------------------------- help
usage() {
    if [ "$UI_LANG" = en ]; then
        cat <<'USAGE'
wonderful-bash - Bash Pretty Prompt installer

Usage:
  ./install.sh                 interactive style selection
  ./install.sh -y              reuse saved choices (defaults if none)
  ./install.sh --uninstall     uninstall (remove bashrc block and config dir)
  ./install.sh --bashrc FILE   write to the given rc file (default ~/.bashrc)
  ./install.sh --lang LANG     UI language: zh | en (default: auto by locale)

Environment:
  WB_BASHRC   same as --bashrc
  WB_LANG     same as --lang
USAGE
    else
        cat <<'USAGE'
wonderful-bash — Bash Pretty Prompt installer

用法:
  ./install.sh                 交互式选择样式
  ./install.sh -y              使用上次的配置（无记录则用默认值）
  ./install.sh --uninstall     卸载（移除 bashrc 中的块和配置目录）
  ./install.sh --bashrc FILE   写到指定的 rc 文件（默认 ~/.bashrc）
  ./install.sh --lang LANG     界面语言：zh | en（默认按 locale 自动判断）

环境变量:
  WB_BASHRC   等同 --bashrc
  WB_LANG     等同 --lang
USAGE
    fi
}

# ---------------------------------------------------------------- arguments
ASSUME_YES=0
DO_UNINSTALL=0

while [ $# -gt 0 ]; do
    case $1 in
        -y|--yes)       ASSUME_YES=1; shift ;;
        -u|--uninstall) DO_UNINSTALL=1; shift ;;
        --bashrc)
            [ $# -ge 2 ] || die "$(msg err_arg_needed --bashrc)"
            BASHRC=$2; shift 2 ;;
        --lang)
            [ $# -ge 2 ] || die "$(msg err_arg_needed --lang)"
            lang=''
            lang=$(normalize_lang "$2") || die "$(msg err_bad_lang "$2")"
            UI_LANG=$lang; shift 2 ;;
        -h|--help)      usage; exit 0 ;;
        *)              die "$(msg err_unknown_arg "$1")" ;;
    esac
done

# ---------------------------------------------------------------- prompt
# ask <title> <default index> <options...>   result in CHOICE
ask() {
    local t=$1 def=$2 i n ans
    shift 2
    local -a opts=("${@}")
    n=${#opts[@]}
    if (( def < 1 || def > n )); then def=1; fi

    if (( ASSUME_YES )) || [ ! -t 0 ]; then
        CHOICE=$def
        printf '%s%s%s → %s\n' "$C_D" "$t" "$C_R" "${opts[def-1]}"
        return 0
    fi

    printf '\n%s%s%s\n' "$C_C" "$t" "$C_R"
    for ((i = 0; i < n; i++)); do
        if (( i + 1 == def )); then
            printf '  %s[%d]%s %s %s%s%s\n' "$C_B" $((i + 1)) "$C_R" "${opts[i]}" "$C_D" "$(msg lbl_default)" "$C_R"
        else
            printf '  %s[%d]%s %s\n' "$C_D" $((i + 1)) "$C_R" "${opts[i]}"
        fi
    done
    while :; do
        printf '%s' "$(msg p_choose "$n")"
        ans=''
        read -r ans || true
        [ -z "$ans" ] && ans=$def
        if [[ $ans =~ ^[0-9]+$ ]] && (( ans >= 1 && ans <= n )); then
            CHOICE=$ans
            return 0
        fi
        msg p_invalid
        printf '\n'
    done
}

# ask_text <title> <default>   result in REPLY_TEXT
ask_text() {
    local t=$1 def=$2
    if (( ASSUME_YES )) || [ ! -t 0 ]; then
        REPLY_TEXT=$def
        printf '%s%s%s → %s\n' "$C_D" "$t" "$C_R" "$def"
        return 0
    fi
    printf '\n%s%s%s\n' "$C_C" "$t" "$C_R"
    printf '%s' "$(msg p_input "$def")"
    REPLY_TEXT=''
    read -r REPLY_TEXT || true
    [ -z "$REPLY_TEXT" ] && REPLY_TEXT=$def
}

# ---------------------------------------------------------------- defaults
OPT_LOGO='auto'
OPT_CORNERS='round'
OPT_GIT=1
OPT_TIME='hms'
OPT_LAYOUT='compact'
OPT_STATUS=1

if [ -r "$CHOICES_FILE" ]; then
    while IFS='=' read -r k v; do
        case $k in
            logo)    [ -n "$v" ] && OPT_LOGO=$v ;;
            corners) [ -n "$v" ] && OPT_CORNERS=$v ;;
            git)     [ -n "$v" ] && OPT_GIT=$v ;;
            time)    [ -n "$v" ] && OPT_TIME=$v ;;
            layout)  [ -n "$v" ] && OPT_LAYOUT=$v ;;
            status)  [ -n "$v" ] && OPT_STATUS=$v ;;
        esac
    done < "$CHOICES_FILE"
fi

# ---------------------------------------------------------------- generator
# @@X@@ placeholders are substituted, then the result is written to
# ~/.config/wonderful-bash/prompt.sh
build_prompt() {
    local tpl v
    tpl=$(cat <<'TPL'
# wonderful-bash — bash pretty prompt
# Generated by install.sh v@@VERSION@@ on @@DATE@@
# Options: logo=@@LOGO@@ corners=@@CORNERS@@ git=@@GIT@@ time=@@TIME@@ layout=@@LAYOUT@@
# Colors: edit the "palette" block below.
# Options: rerun install.sh, or edit ~/.config/wonderful-bash/choices and run it with -y.

# ---------------- palette (256-color indexes) ----------------
__wb_c_logo_bg=31;    __wb_c_logo_fg=231
__wb_c_user_bg=237;   __wb_c_user_fg=253
__wb_c_git_bg=60;     __wb_c_git_fg=255
__wb_c_path_fg=39
__wb_c_time_fg=245
__wb_c_dot_clean=114; __wb_c_dot_dirty=214
__wb_c_status_ok=114;  __wb_c_status_bad=196

# ---------------- UTF-8 capability ----------------
# Prompt glyphs (Nerd Font icons, powerline arcs, the git dot) are multibyte.
# In a non-UTF-8 locale bash mangles them, so degrade to plain ASCII-safe text.
__wb_utf8=1
case ${LC_ALL:-${LC_CTYPE:-${LANG:-}}} in
    *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*) ;;
    *) __wb_utf8=0 ;;
esac
__wb_dot='●'; __wb_status_char='✓'
if (( ! __wb_utf8 )); then __wb_dot='*'; __wb_status_char='ok'; fi

# ---------------- segment corners ----------------
__wb_plain=0
__wb_lc=''
__wb_rc=''
case "@@CORNERS@@" in
    round)       __wb_lc=$'\ue0b6'; __wb_rc=$'\ue0b4' ;;
    round-right) __wb_lc='';        __wb_rc=$'\ue0b4' ;;
    round-left)  __wb_lc=$'\ue0b6'; __wb_rc='' ;;
    square)      __wb_lc='';        __wb_rc='' ;;
    plain)       __wb_lc='';        __wb_rc=''; __wb_plain=1 ;;
esac
# Non-UTF-8 locale: drop the powerline arcs and keep the text only.
if (( ! __wb_utf8 )); then
    __wb_plain=1
    __wb_lc=''; __wb_rc=''
fi

# ---------------- time / layout ----------------
case "@@TIME@@" in
    off)      __wb_time='' ;;
    hm)       __wb_time='\A' ;;
    hms)      __wb_time='\t' ;;
    datetime) __wb_time='\D{%m-%d %H:%M}' ;;
    ampm)     __wb_time='\@' ;;
    *)        __wb_time='' ;;
esac

case "@@LAYOUT@@" in
    loose) __wb_newline='\n\n' ;;   # info line, blank line, prompt line
    *)     __wb_newline='' ;;
esac

__wb_show_git=@@GIT@@
__wb_show_status=@@STATUS@@

# ---------------- distro logo ----------------
__wb_glyph() {
    case "$1" in
        arch|archarm|arch32)             printf '%s' $'\uf303' ;;
        archcraft)                       printf '%s' $'\uf345' ;;
        archlabs)                        printf '%s' $'\uf31e' ;;
        arcolinux)                       printf '%s' $'\uf346' ;;
        artix)                           printf '%s' $'\uf31f' ;;
        endeavouros|endeavour)           printf '%s' $'\uf322' ;;
        garuda)                          printf '%s' $'\uf337' ;;
        cachyos)                         printf '%s' $'\uf385' ;;
        manjaro|manjaro-arm)             printf '%s' $'\uf312' ;;
        ubuntu|neon)                     printf '%s' $'\uf31b' ;;
        debian)                          printf '%s' $'\uf306' ;;
        linuxmint|lmde)                  printf '%s' $'\uf30e' ;;
        pop|pop_os)                      printf '%s' $'\uf32a' ;;
        elementary|elementaryos)         printf '%s' $'\uf309' ;;
        zorin)                           printf '%s' $'\uf32f' ;;
        kali)                            printf '%s' $'\uf327' ;;
        parrot)                          printf '%s' $'\uf329' ;;
        deepin)                          printf '%s' $'\uf321' ;;
        mx|mxlinux)                      printf '%s' $'\uf33f' ;;
        devuan)                          printf '%s' $'\uf307' ;;
        alpine)                          printf '%s' $'\uf300' ;;
        void)                            printf '%s' $'\uf32e' ;;
        gentoo)                          printf '%s' $'\uf30d' ;;
        nixos)                           printf '%s' $'\uf313' ;;
        fedora)                          printf '%s' $'\uf30a' ;;
        centos)                          printf '%s' $'\uf304' ;;
        rhel|redhat)                     printf '%s' $'\uf316' ;;
        rocky)                           printf '%s' $'\uf32b' ;;
        almalinux)                       printf '%s' $'\uf31d' ;;
        opensuse-tumbleweed|tumbleweed)  printf '%s' $'\uf37d' ;;
        opensuse-leap|leap)              printf '%s' $'\uf37e' ;;
        opensuse|suse|sles)              printf '%s' $'\uf314' ;;
        solus)                           printf '%s' $'\uf32d' ;;
        slackware)                       printf '%s' $'\uf318' ;;
        mageia)                          printf '%s' $'\uf310' ;;
        raspbian|raspberrypi)            printf '%s' $'\uf315' ;;
        freebsd)                         printf '%s' $'\uf30c' ;;
        openbsd)                         printf '%s' $'\uf328' ;;
        guix)                            printf '%s' $'\uf325' ;;
        openwrt)                         printf '%s' $'\uf382' ;;
        tails)                           printf '%s' $'\uf343' ;;
        qubes)                           printf '%s' $'\uf342' ;;
        *)                               printf '%s' $'\uf31a' ;;
    esac
}

__wb_distro_id() {
    local id=''
    if [ -r /etc/os-release ]; then
        id=$(sed -n 's/^ID=//p' /etc/os-release 2>/dev/null | head -n1 | tr -d '"')
    fi
    [ -n "$id" ] || id=${OSTYPE:-unknown}
    printf '%s' "$id"
}

__wb_show_logo=1
__wb_logo_glyph=''
case "@@LOGO@@" in
    off)  __wb_show_logo=0 ;;
    auto) __wb_logo_glyph=$(__wb_glyph "$(__wb_distro_id)") ;;
    *)    __wb_logo_glyph=$(__wb_glyph "@@LOGO@@") ;;
esac
if (( ! __wb_utf8 )); then __wb_show_logo=0; fi

# ---------------- segment assembly ----------------
# NOTE: the \e and \[ \] sequences must be literal text at the moment PS1 is
# assigned. Storing them in a variable first and expanding with ${VAR} prints
# them verbatim, because bash does not decode escapes twice.
__wb_seg() {  # $1=background (0=none) $2=foreground $3=content
    local bg=$1 fg=$2
    if (( __wb_plain )) || (( bg == 0 )); then
        if (( __wb_plain && bg != 0 )); then fg=$bg; fi
        __wb_out+='\[\e[38;5;'"${fg}"'m\]'"$3"'\[\e[0m\]'
        return 0
    fi
    __wb_out+='\[\e[38;5;'"${bg}"'m\e[49m\]'"${__wb_lc}"
    __wb_out+='\[\e[48;5;'"${bg}"'m\e[38;5;'"${fg}"'m\]'"$3"
    __wb_out+='\[\e[38;5;'"${bg}"'m\e[49m\]'"${__wb_rc}"
    __wb_out+='\[\e[0m\]'
}

__wb_git() {
    local b
    __wb_branch=''
    if ! b=$(GIT_OPTIONAL_LOCKS=0 git symbolic-ref --short HEAD 2>/dev/null); then
        b="@$(GIT_OPTIONAL_LOCKS=0 git rev-parse --short HEAD 2>/dev/null)" || return 1
    fi
    [ -n "$b" ] || return 1
    if [ -n "$(GIT_OPTIONAL_LOCKS=0 git status --porcelain 2>/dev/null)" ]; then
        __wb_branch="$b"'\[\e[38;5;'"${__wb_c_dot_dirty}"'m\]'"${__wb_dot}"'\[\e[38;5;'"${__wb_c_git_fg}"'m\]'
    else
        __wb_branch="$b"'\[\e[38;5;'"${__wb_c_dot_clean}"'m\]'"${__wb_dot}"'\[\e[38;5;'"${__wb_c_git_fg}"'m\]'
    fi
    return 0
}

__wb_status() {
    __wb_last_status=$?          # runs first in PROMPT_COMMAND
}

__wb_prompt() {
    __wb_out=''
    if (( __wb_show_logo )) && [ -n "$__wb_logo_glyph" ]; then
        __wb_seg "$__wb_c_logo_bg" "$__wb_c_logo_fg" " ${__wb_logo_glyph} "
        __wb_out+=' '
    fi
    __wb_seg "$__wb_c_user_bg" "$__wb_c_user_fg" ' \u@\h '
    __wb_out+=' '
    __wb_seg 0 "$__wb_c_path_fg" '\w'
    if (( __wb_show_git )) && __wb_git; then
        __wb_out+=' '
        __wb_seg "$__wb_c_git_bg" "$__wb_c_git_fg" " ${__wb_branch} "
    fi
    if [ -n "$__wb_time" ]; then
        __wb_out+=' '
        __wb_seg 0 "$__wb_c_time_fg" "$__wb_time"
    fi
    if (( __wb_show_status )); then
        __wb_out+=' '
        if [ "${__wb_last_status:-0}" -eq 0 ]; then
            __wb_seg 0 "$__wb_c_status_ok" "$__wb_status_char"
        else
            __wb_seg 0 "$__wb_c_status_bad" "$__wb_last_status"
        fi
    fi
    __wb_out+="${__wb_newline}"
    __wb_out+='\[\e[0m\]\$ '
    PS1=$__wb_out
}

# Rebuild PROMPT_COMMAND so that status capture runs first and prompt rendering
# runs last. Running last matters: while some *other* prompt implementation is
# still installed (stale function from an old ~/.bashrc, another plugin), it will
# overwrite PS1 earlier in the list and lose to us instead of the other way round.
__wb_hook() {
    local e pc
    if [[ $(declare -p PROMPT_COMMAND 2>/dev/null) == 'declare -a'* ]]; then
        local -a keep=()
        for e in "${PROMPT_COMMAND[@]}"; do
            case $e in '__wb_status'|'__wb_prompt') continue ;; esac
            keep+=("$e")
        done
        PROMPT_COMMAND=('__wb_status' "${keep[@]}" '__wb_prompt')
    else
        pc=${PROMPT_COMMAND-}
        if [ -n "$pc" ]; then
            pc=$(printf '%s' "$pc" | sed -e 's/__wb_status//g' -e 's/__wb_prompt//g' \
                -e 's/; *;/;/g' -e 's/^[;[:space:]]*//' -e 's/[;[:space:]]*$//')
        fi
        if [ -n "$pc" ]; then
            PROMPT_COMMAND="__wb_status; $pc; __wb_prompt"
        else
            PROMPT_COMMAND='__wb_status; __wb_prompt'
        fi
    fi
}

# Only for interactive shells. Non-interactive shells still get the functions
# defined, which keeps preview and the test suite working.
if [ -n "${PS1-}" ]; then
    __wb_hook
    __wb_prompt
fi
TPL
)
    tpl=${tpl//@@VERSION@@/$WB_VERSION}
    tpl=${tpl//@@DATE@@/$(date +%F)}
    tpl=${tpl//@@LOGO@@/$OPT_LOGO}
    tpl=${tpl//@@CORNERS@@/$OPT_CORNERS}
    tpl=${tpl//@@GIT@@/$OPT_GIT}
    tpl=${tpl//@@STATUS@@/$OPT_STATUS}
    tpl=${tpl//@@TIME@@/$OPT_TIME}
    tpl=${tpl//@@LAYOUT@@/$OPT_LAYOUT}
    printf '%s\n' "$tpl"
}

# ---------------------------------------------------------------- files
write_choices() {
    {
        printf 'logo=%s\n' "$OPT_LOGO"
        printf 'corners=%s\n' "$OPT_CORNERS"
        printf 'git=%s\n' "$OPT_GIT"
        printf 'time=%s\n' "$OPT_TIME"
        printf 'layout=%s\n' "$OPT_LAYOUT"
        printf 'status=%s\n' "$OPT_STATUS"
    } > "$CHOICES_FILE"
}

patch_bashrc() {
    local tmp
    [ -e "$BASHRC" ] || : > "$BASHRC"
    cp -f "$BASHRC" "${BASHRC}.wonderful-bash.bak" 2>/dev/null || true
    tmp=$(mktemp) || die "$(msg err_mktemp)"
    awk -v b="$MARK_BEGIN" -v e="$MARK_END" '
        $0 == b { skip = 1; next }
        $0 == e { skip = 0; next }
        !skip
    ' "$BASHRC" > "$tmp"
    # make sure the block starts on a fresh line
    if [ -s "$tmp" ] && [ -n "$(tail -c 1 "$tmp")" ]; then
        printf '\n' >> "$tmp"
    fi
    {
        printf '%s\n' "$MARK_BEGIN"
        printf '[ -r %s ] && . %s\n' "'$PROMPT_FILE'" "'$PROMPT_FILE'"
        printf '%s\n' "$MARK_END"
    } >> "$tmp"
    cat "$tmp" > "$BASHRC"
    rm -f "$tmp"
}

do_install() {
    mkdir -p "$WB_DIR" || die "$(msg err_mkdir "$WB_DIR")"
    build_prompt > "${PROMPT_FILE}.tmp" || die "$(msg err_generate)"
    bash -n "${PROMPT_FILE}.tmp" || die "$(msg err_syntax)"
    mv -f "${PROMPT_FILE}.tmp" "$PROMPT_FILE" || die "$(msg err_write "$PROMPT_FILE")"
    write_choices
    patch_bashrc
    ok "$(msg ok_written "$PROMPT_FILE")"
    ok "$(msg ok_registered "$BASHRC" "${BASHRC}.wonderful-bash.bak")"
}

do_uninstall() {
    case $WB_DIR in
        */wonderful-bash) ;;
        *) die "$(msg err_bad_dir "$WB_DIR")" ;;
    esac
    if [ -f "$BASHRC" ]; then
        local tmp
        cp -f "$BASHRC" "${BASHRC}.wonderful-bash.bak" 2>/dev/null || true
        tmp=$(mktemp) || die "$(msg err_mktemp)"
        awk -v b="$MARK_BEGIN" -v e="$MARK_END" '
            $0 == b { skip = 1; next }
            $0 == e { skip = 0; next }
            !skip
        ' "$BASHRC" > "$tmp"
        cat "$tmp" > "$BASHRC"
        rm -f "$tmp"
        ok "$(msg ok_removed_rc "$BASHRC")"
    fi
    if [ -d "$WB_DIR" ]; then
        rm -rf -- "$WB_DIR"
        ok "$(msg ok_removed_dir "$WB_DIR")"
    fi
    say "$(msg t_reopen "$BASHRC")"
}

# ---------------------------------------------------------------- preview
can_preview() {
    (( BASH_VERSINFO[0] > 4 )) && return 0
    (( BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] >= 4 )) && return 0
    return 1
}

preview() {
    local f=$1
    can_preview || return 1
    bash -c 'source "$1"; __wb_prompt; printf "%s" "${PS1@P}"' _ "$f" 2>/dev/null
}

# ---------------------------------------------------------------- main flow
if (( DO_UNINSTALL )); then
    do_uninstall
    exit 0
fi

command -v bash >/dev/null || die "$(msg err_no_bash)"
[ -n "${BASH_VERSION-}" ] || die "$(msg err_not_bash)"

head2 "$(msg t_header "$WB_VERSION")"
say "$(msg t_installdir "$WB_DIR")"
say "$(msg t_rcfile "$BASHRC")"

# 1) distro logo
case $OPT_LOGO in
    auto) def=1 ;;
    off)  def=2 ;;
    *)    def=3 ;;
esac
ask "$(msg t_logo)" "$def" \
    "$(msg o_auto)" \
    "$(msg o_off)" \
    "$(msg o_manual)"
case $CHOICE in
    1) OPT_LOGO='auto' ;;
    2) OPT_LOGO='off' ;;
    3)
        case $OPT_LOGO in auto|off) cur='arch' ;; *) cur=$OPT_LOGO ;; esac
        ask_text "$(msg t_distro_id)" "$cur"
        OPT_LOGO=$REPLY_TEXT
        ;;
esac

# 2) corners
case $OPT_CORNERS in
    round)       def=1 ;;
    round-right) def=2 ;;
    square)      def=3 ;;
    round-left)  def=4 ;;
    plain)       def=5 ;;
    *)           def=1 ;;
esac
ask "$(msg t_corners)" "$def" \
    "$(msg o_c_round)" \
    "$(msg o_c_round_right)" \
    "$(msg o_c_square)" \
    "$(msg o_c_round_left)" \
    "$(msg o_c_plain)"
case $CHOICE in
    1) OPT_CORNERS='round' ;;
    2) OPT_CORNERS='round-right' ;;
    3) OPT_CORNERS='square' ;;
    4) OPT_CORNERS='round-left' ;;
    5) OPT_CORNERS='plain' ;;
esac

# 3) git segment
if [ "$OPT_GIT" = '0' ]; then def=2; else def=1; fi
ask "$(msg t_git)" "$def" \
    "$(msg o_git_on)" \
    "$(msg o_git_off)"
if [ "$CHOICE" = '1' ]; then OPT_GIT=1; else OPT_GIT=0; fi

# 4) time format
case $OPT_TIME in
    off)      def=1 ;;
    hm)       def=2 ;;
    hms)      def=3 ;;
    datetime) def=4 ;;
    ampm)     def=5 ;;
    *)        def=1 ;;
esac
ask "$(msg t_time)" "$def" \
    "$(msg o_t_off)" \
    "$(msg o_t_hm)" \
    "$(msg o_t_hms)" \
    "$(msg o_t_datetime)" \
    "$(msg o_t_ampm)"
case $CHOICE in
    1) OPT_TIME='off' ;;
    2) OPT_TIME='hm' ;;
    3) OPT_TIME='hms' ;;
    4) OPT_TIME='datetime' ;;
    5) OPT_TIME='ampm' ;;
esac

# 5) layout
if [ "$OPT_LAYOUT" = 'loose' ]; then def=2; else def=1; fi
ask "$(msg t_layout)" "$def" \
    "$(msg o_l_compact)" \
    "$(msg o_l_loose)"
if [ "$CHOICE" = '1' ]; then OPT_LAYOUT='compact'; else OPT_LAYOUT='loose'; fi

# 6) exit status
if [ "$OPT_STATUS" = '0' ]; then def=2; else def=1; fi
ask "$(msg t_status)" "$def" \
    "$(msg o_status_on)" \
    "$(msg o_status_off)"
if [ "$CHOICE" = '1' ]; then OPT_STATUS=1; else OPT_STATUS=0; fi

# summary + preview
head2 "$(msg t_summary)"
printf '  %-8s %s\n' logo "$OPT_LOGO" corners "$OPT_CORNERS"
printf '  %-8s %s\n' git "$OPT_GIT" time "$OPT_TIME"
printf '  %-8s %s\n' layout "$OPT_LAYOUT" status "$OPT_STATUS"

mkdir -p "$WB_DIR" 2>/dev/null || die "$(msg err_mkdir "$WB_DIR")"
build_prompt > "${PROMPT_FILE}.preview" 2>/dev/null || die "$(msg err_generate)"
head2 "$(msg t_preview)"
if preview "${PROMPT_FILE}.preview"; then
    printf '\n'
else
    warn "$(msg warn_no_preview)"
fi
rm -f "${PROMPT_FILE}.preview"

if (( ! ASSUME_YES )) && [ -t 0 ]; then
    printf '\n'
    printf '%s' "$(msg b_confirm "$PROMPT_FILE" "$BASHRC")"
    ans=''
    read -r ans || true
    case $ans in
        [nN]*) rmdir "$WB_DIR" 2>/dev/null; say "$(msg t_cancelled)"; exit 0 ;;
    esac
fi

do_install

printf '\n'
say "$(msg t_reopen "$BASHRC")"
say "$(msg t_change "$0" "$CHOICES_FILE" "$0")"
say "$(msg t_uninstall "$0")"
