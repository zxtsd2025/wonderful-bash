#!/usr/bin/env bash
# wonderful-bash — Bash Pretty Prompt
# 一键安装 / 重新配置 / 卸载
#
#   ./install.sh              # 交互式选择
#   ./install.sh -y           # 全部用上次的配置（没有则用默认值）
#   ./install.sh --uninstall  # 卸载
#
# 仅依赖 bash 与 git（git 段可关），生成的文件不依赖本脚本。

set -u

WB_VERSION='1.0.0'
WB_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/wonderful-bash"
PROMPT_FILE="${WB_DIR}/prompt.sh"
CHOICES_FILE="${WB_DIR}/choices"
BASHRC="${WB_BASHRC:-$HOME/.bashrc}"

MARK_BEGIN='# >>> wonderful-bash prompt >>>'
MARK_END='# <<< wonderful-bash prompt <<<'

# ---------------------------------------------------------------- 输出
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

usage() {
    cat <<'USAGE'
wonderful-bash — Bash Pretty Prompt installer

用法:
  ./install.sh                 交互式选择样式
  ./install.sh -y              使用上次的配置（无记录则用默认值）
  ./install.sh --uninstall     卸载（移除 bashrc 中的块和配置目录）
  ./install.sh --bashrc FILE   写到指定的 rc 文件（默认 ~/.bashrc）

环境变量:
  WB_BASHRC   等同 --bashrc
USAGE
}

# ---------------------------------------------------------------- 询问
ASSUME_YES=0
DO_UNINSTALL=0

while [ $# -gt 0 ]; do
    case $1 in
        -y|--yes)       ASSUME_YES=1; shift ;;
        -u|--uninstall) DO_UNINSTALL=1; shift ;;
        --bashrc)       [ $# -ge 2 ] || die "--bashrc 需要一个参数"; BASHRC=$2; shift 2 ;;
        -h|--help)      usage; exit 0 ;;
        *)              die "未知参数: $1（用 --help 查看用法）" ;;
    esac
done

# ask <标题> <默认序号> <选项...>  结果写入 CHOICE
ask() {
    local t=$1 def=$2 i n ans
    shift 2
    local -a opts=("$@")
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
            printf '  %s[%d]%s %s %s(默认)%s\n' "$C_B" $((i + 1)) "$C_R" "${opts[i]}" "$C_D" "$C_R"
        else
            printf '  %s[%d]%s %s\n' "$C_D" $((i + 1)) "$C_R" "${opts[i]}"
        fi
    done
    while :; do
        printf '选择 [1-%d，回车=默认]: ' "$n"
        ans=''
        read -r ans || true
        [ -z "$ans" ] && ans=$def
        if [[ $ans =~ ^[0-9]+$ ]] && (( ans >= 1 && ans <= n )); then
            CHOICE=$ans
            return 0
        fi
        printf '  无效输入，请重试\n'
    done
}

# ask_text <标题> <默认值>  结果写入 REPLY_TEXT
ask_text() {
    local t=$1 def=$2
    if (( ASSUME_YES )) || [ ! -t 0 ]; then
        REPLY_TEXT=$def
        printf '%s%s%s → %s\n' "$C_D" "$t" "$C_R" "$def"
        return 0
    fi
    printf '\n%s%s%s\n' "$C_C" "$t" "$C_R"
    printf '输入 [回车=%s]: ' "$def"
    REPLY_TEXT=''
    read -r REPLY_TEXT || true
    [ -z "$REPLY_TEXT" ] && REPLY_TEXT=$def
}

# ---------------------------------------------------------------- 默认配置
OPT_LOGO='auto'
OPT_CORNERS='round'
OPT_GIT=1
OPT_TIME='hms'
OPT_LAYOUT='compact'

if [ -r "$CHOICES_FILE" ]; then
    while IFS='=' read -r k v; do
        case $k in
            logo)    [ -n "$v" ] && OPT_LOGO=$v ;;
            corners) [ -n "$v" ] && OPT_CORNERS=$v ;;
            git)     [ -n "$v" ] && OPT_GIT=$v ;;
            time)    [ -n "$v" ] && OPT_TIME=$v ;;
            layout)  [ -n "$v" ] && OPT_LAYOUT=$v ;;
        esac
    done < "$CHOICES_FILE"
fi

# ---------------------------------------------------------------- 生成脚本
# 模板里的 @@X@@ 由变量替换后写入 ~/.config/wonderful-bash/prompt.sh
build_prompt() {
    local tpl v
    tpl=$(cat <<'TPL'
# wonderful-bash — bash pretty prompt
# 由 install.sh v@@VERSION@@ 生成于 @@DATE@@
# 选项: logo=@@LOGO@@ corners=@@CORNERS@@ git=@@GIT@@ time=@@TIME@@ layout=@@LAYOUT@@
# 改配色 → 编辑下面“调色板”；改选项 → 重新运行 install.sh

# ---------------- 调色板（256 色索引） ----------------
__wb_c_logo_bg=31;    __wb_c_logo_fg=231
__wb_c_user_bg=237;   __wb_c_user_fg=253
__wb_c_git_bg=60;     __wb_c_git_fg=255
__wb_c_path_fg=39
__wb_c_time_fg=245
__wb_c_dot_clean=114; __wb_c_dot_dirty=214

# ---------------- 端点字形（圆角/尖角） ----------------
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

# ---------------- 时间 / 布局 ----------------
case "@@TIME@@" in
    off)      __wb_time='' ;;
    hm)       __wb_time='\A' ;;
    hms)      __wb_time='\t' ;;
    datetime) __wb_time='\D{%m-%d %H:%M}' ;;
    ampm)     __wb_time='\@' ;;
    *)        __wb_time='' ;;
esac

case "@@LAYOUT@@" in
    loose) __wb_newline='\n' ;;
    *)     __wb_newline='' ;;
esac

__wb_show_git=@@GIT@@

# ---------------- 发行版 logo ----------------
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

# ---------------- 片段拼装 ----------------
# 注意：颜色/字形的 \e 与 \[ \] 必须是“赋值 PS1 时”就存在的字面量，
# 先塞进变量再用 ${VAR} 注入 PS1 的话 bash 不会二次解码，会原样打印。
__wb_seg() {  # $1=背景色(0=无背景) $2=前景色 $3=内容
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
        __wb_branch="$b"'\[\e[38;5;'"${__wb_c_dot_dirty}"'m\]●\[\e[38;5;'"${__wb_c_git_fg}"'m\]'
    else
        __wb_branch="$b"'\[\e[38;5;'"${__wb_c_dot_clean}"'m\]●\[\e[38;5;'"${__wb_c_git_fg}"'m\]'
    fi
    return 0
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
    __wb_out+="${__wb_newline}"
    __wb_out+='\[\e[0m\]\$ '
    PS1=$__wb_out
}

__wb_hook() {
    local entry='__wb_prompt'
    if [[ $(declare -p PROMPT_COMMAND 2>/dev/null) == 'declare -a'* ]]; then
        case " ${PROMPT_COMMAND[*]} " in
            *" $entry "*) ;;
            *) PROMPT_COMMAND=("$entry" "${PROMPT_COMMAND[@]}") ;;
        esac
    else
        case ${PROMPT_COMMAND-} in
            "$entry"|"$entry"*) ;;
            '') PROMPT_COMMAND=$entry ;;
            *)  PROMPT_COMMAND="$entry; ${PROMPT_COMMAND}" ;;
        esac
    fi
}

# 只对交互式 shell 生效（非交互时保留函数定义，方便预览/测试）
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
    tpl=${tpl//@@TIME@@/$OPT_TIME}
    tpl=${tpl//@@LAYOUT@@/$OPT_LAYOUT}
    printf '%s\n' "$tpl"
}

# ---------------------------------------------------------------- 写文件
write_choices() {
    {
        printf 'logo=%s\n' "$OPT_LOGO"
        printf 'corners=%s\n' "$OPT_CORNERS"
        printf 'git=%s\n' "$OPT_GIT"
        printf 'time=%s\n' "$OPT_TIME"
        printf 'layout=%s\n' "$OPT_LAYOUT"
    } > "$CHOICES_FILE"
}

patch_bashrc() {
    local tmp
    [ -e "$BASHRC" ] || : > "$BASHRC"
    cp -f "$BASHRC" "${BASHRC}.wonderful-bash.bak" 2>/dev/null || true
    tmp=$(mktemp) || die "mktemp 失败"
    awk -v b="$MARK_BEGIN" -v e="$MARK_END" '
        $0 == b { skip = 1; next }
        $0 == e { skip = 0; next }
        !skip
    ' "$BASHRC" > "$tmp"
    # 保证块从新的一行开始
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
    mkdir -p "$WB_DIR" || die "无法创建 $WB_DIR"
    build_prompt > "${PROMPT_FILE}.tmp" || die "生成 prompt.sh 失败"
    bash -n "${PROMPT_FILE}.tmp" || die "生成的脚本语法有误（这是 bug，请反馈）"
    mv -f "${PROMPT_FILE}.tmp" "$PROMPT_FILE" || die "写入 $PROMPT_FILE 失败"
    write_choices
    patch_bashrc
    ok "已写入 $PROMPT_FILE"
    ok "已在 $BASHRC 注册（原文件备份为 ${BASHRC}.wonderful-bash.bak）"
}

do_uninstall() {
    case $WB_DIR in
        */wonderful-bash) ;;
        *) die "配置目录路径异常（$WB_DIR），拒绝删除" ;;
    esac
    if [ -f "$BASHRC" ]; then
        local tmp
        cp -f "$BASHRC" "${BASHRC}.wonderful-bash.bak" 2>/dev/null || true
        tmp=$(mktemp) || die "mktemp 失败"
        awk -v b="$MARK_BEGIN" -v e="$MARK_END" '
            $0 == b { skip = 1; next }
            $0 == e { skip = 0; next }
            !skip
        ' "$BASHRC" > "$tmp"
        cat "$tmp" > "$BASHRC"
        rm -f "$tmp"
        ok "已从 $BASHRC 移除注册"
    fi
    if [ -d "$WB_DIR" ]; then
        rm -rf -- "$WB_DIR"
        ok "已删除 $WB_DIR"
    fi
    say "重新打开终端，或执行 source $BASHRC 生效。"
}

# ---------------------------------------------------------------- 预览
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

# ---------------------------------------------------------------- 主流程
if (( DO_UNINSTALL )); then
    do_uninstall
    exit 0
fi

command -v bash >/dev/null || die "找不到 bash"
[ -n "${BASH_VERSION-}" ] || die "请用 bash 运行本脚本"

head2 "wonderful-bash — Bash Pretty Prompt v${WB_VERSION}"
say "安装目录: $WB_DIR"
say "Rc 文件  : $BASHRC"

# 1) 发行版 logo
case $OPT_LOGO in
    auto) def=1 ;;
    off)  def=2 ;;
    *)    def=3 ;;
esac
ask "发行版 logo" "$def" \
    "自动识别发行版" \
    "关闭" \
    "手动指定发行版"
case $CHOICE in
    1) OPT_LOGO='auto' ;;
    2) OPT_LOGO='off' ;;
    3)
        case $OPT_LOGO in auto|off) cur='arch' ;; *) cur=$OPT_LOGO ;; esac
        ask_text "发行版 ID（arch / ubuntu / fedora / debian / manjaro / nixos / opensuse-tumbleweed / gentoo / void ...）" "$cur"
        OPT_LOGO=$REPLY_TEXT
        ;;
esac

# 2) 端点样式
case $OPT_CORNERS in
    round)       def=1 ;;
    round-right) def=2 ;;
    square)      def=3 ;;
    round-left)  def=4 ;;
    plain)       def=5 ;;
    *)           def=1 ;;
esac
ask "端点样式" "$def" \
    "全部圆角" \
    "后圆角（左侧平直、右侧圆）" \
    "全部尖角（直角底色块）" \
    "后尖角（左侧圆、右侧平直）" \
    "没有特殊角（纯文字，无底色块）"
case $CHOICE in
    1) OPT_CORNERS='round' ;;
    2) OPT_CORNERS='round-right' ;;
    3) OPT_CORNERS='square' ;;
    4) OPT_CORNERS='round-left' ;;
    5) OPT_CORNERS='plain' ;;
esac

# 3) Git 段
if [ "$OPT_GIT" = '0' ]; then def=2; else def=1; fi
ask "Git 状态" "$def" \
    "显示（分支 + 干净/脏 圆点）" \
    "不显示"
if [ "$CHOICE" = '1' ]; then OPT_GIT=1; else OPT_GIT=0; fi

# 4) 时间格式
case $OPT_TIME in
    off)      def=1 ;;
    hm)       def=2 ;;
    hms)      def=3 ;;
    datetime) def=4 ;;
    ampm)     def=5 ;;
    *)        def=1 ;;
esac
ask "时间显示" "$def" \
    "关闭" \
    "24 小时 HH:MM" \
    "24 小时 HH:MM:SS" \
    "日期 + 时间 MM-DD HH:MM" \
    "12 小时制 am/pm"
case $CHOICE in
    1) OPT_TIME='off' ;;
    2) OPT_TIME='hm' ;;
    3) OPT_TIME='hms' ;;
    4) OPT_TIME='datetime' ;;
    5) OPT_TIME='ampm' ;;
esac

# 5) 布局
if [ "$OPT_LAYOUT" = 'loose' ]; then def=2; else def=1; fi
ask "布局" "$def" \
    "紧凑（所有内容一行）" \
    "宽松（信息一行，提示符另起一行）"
if [ "$CHOICE" = '1' ]; then OPT_LAYOUT='compact'; else OPT_LAYOUT='loose'; fi

# 摘要 + 预览
head2 "配置摘要"
printf '  %-8s %s\n' logo "$OPT_LOGO" corners "$OPT_CORNERS"
printf '  %-8s %s\n' git "$OPT_GIT" time "$OPT_TIME"
printf '  %-8s %s\n' layout "$OPT_LAYOUT"

mkdir -p "$WB_DIR" 2>/dev/null || die "无法创建 $WB_DIR"
build_prompt > "${PROMPT_FILE}.preview" 2>/dev/null || die "生成失败"
head2 "预览"
if preview "${PROMPT_FILE}.preview"; then
    printf '\n'
else
    warn "当前 bash 版本过低，跳过预览"
fi
rm -f "${PROMPT_FILE}.preview"

if (( ! ASSUME_YES )) && [ -t 0 ]; then
    printf '\n写入 %s 并注册到 %s ? [Y/n] ' "$PROMPT_FILE" "$BASHRC"
    ans=''
    read -r ans || true
    case $ans in
        [nN]*) rmdir "$WB_DIR" 2>/dev/null; say "已取消。"; exit 0 ;;
    esac
fi

do_install

printf '\n'
say "重新打开终端，或执行：source $BASHRC"
say "换选项：再运行一次 $0，或直接改 $CHOICES_FILE 后 $0 -y"
say "卸载  ：$0 --uninstall"
