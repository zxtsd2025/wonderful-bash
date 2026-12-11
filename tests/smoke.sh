#!/usr/bin/env bash
# wonderful-bash 冒烟测试：在临时 HOME 里装一遍，检查生成物、各端点样式、幂等与卸载。
set -u

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d) || { echo "mktemp 失败"; exit 1; }
trap 'rm -rf -- "$work"' EXIT

export HOME="$work/home"
mkdir -p "$HOME"
rc="$HOME/.bashrc"
: > "$rc"
prompt="$HOME/.config/wonderful-bash/prompt.sh"
choices="$HOME/.config/wonderful-bash/choices"
fail=0

# 固定为 UTF-8 locale，保证字形断言不受调用者环境影响
export LANG=C.UTF-8
unset LC_ALL LC_CTYPE 2>/dev/null || true

ok()   { printf 'ok   %s\n' "$*"; }
bad()  { printf 'FAIL %s\n' "$*"; fail=1; }
check() { local name=$1; shift; if "$@" >/dev/null 2>&1; then ok "$name"; else bad "$name"; fi; }

# 一个真实仓库，用来验证 git 段
repo="$work/repo"
mkdir -p "$repo"
(
    cd "$repo" || exit 1
    git init -q -b wbtest .
    git config user.email t@example.com
    git config user.name t
    : > a.txt
    git add a.txt
    git commit -qm init
) >/dev/null 2>&1

install_quiet() { "$root/install.sh" -y --bashrc "$rc" >/dev/null 2>&1; }
render() {
    ( cd "$repo" && bash -c 'source "$1"; __wb_prompt; printf "%s" "${PS1@P}"' _ "$prompt" 2>/dev/null )
}
set_opt() { # key value
    sed -i "s/^$1=.*/$1=$2/" "$choices"
}

# ---- 1. 语法 ----
check "install.sh 语法" bash -n "$root/install.sh"

# ---- 1b. 界面语言 ----
help_en=$(env -u LC_ALL LANG=C.UTF-8 "$root/install.sh" --help 2>&1)
case $help_en in *"Usage:"*) ok "英文 help（LANG=C.UTF-8）" ;; *) bad "英文 help（LANG=C.UTF-8）" ;; esac
case $help_en in *用法*) bad "英文 help 混入中文" ;; *) ok "英文 help 无中文" ;; esac

help_zh=$(env -u LC_ALL LANG=zh_CN.UTF-8 "$root/install.sh" --help 2>&1)
case $help_zh in *"用法:"*) ok "中文 help（LANG=zh_CN.UTF-8）" ;; *) bad "中文 help（LANG=zh_CN.UTF-8）" ;; esac

help_force=$(env -u LC_ALL LANG=zh_CN.UTF-8 WB_LANG=en "$root/install.sh" --help 2>&1)
case $help_force in *"Usage:"*) ok "WB_LANG 覆盖 locale" ;; *) bad "WB_LANG 覆盖 locale" ;; esac

help_flag=$(env -u LC_ALL LANG=C.UTF-8 "$root/install.sh" --lang zh --help 2>&1)
case $help_flag in *"用法:"*) ok "--lang zh" ;; *) bad "--lang zh" ;; esac

if env -u LC_ALL LANG=C.UTF-8 "$root/install.sh" --lang xx --help >/dev/null 2>&1; then
    bad "非法 --lang 应当失败"
else
    ok "非法 --lang 报错"
fi

# ---- 2. 默认安装 ----
check "默认安装" install_quiet
check "生成 prompt.sh" test -f "$prompt"
check "生成脚本语法" bash -n "$prompt"
check "写入 choices" test -s "$choices"
check "bashrc 有注册块" grep -q '>>> wonderful-bash prompt >>>' "$rc"
check "生成脚本注释为英文" bash -c '! grep -qP "[\x{4e00}-\x{9fff}]" "$1"' _ "$prompt"

# 英文安装输出不应出现中文
out_en=$(env -u LC_ALL LANG=C.UTF-8 WB_LANG=en "$root/install.sh" -y --bashrc "$rc" 2>&1)
if printf '%s' "$out_en" | grep -qP '[\x{4e00}-\x{9fff}]'; then
    bad "英文安装输出含中文"
else
    ok "英文安装输出无中文"
fi

# ---- 3. 渲染内容 ----
out=$(render)
case $out in *"$USER@"*) ok "渲染含 user@host" ;; *) bad "渲染含 user@host" ;; esac
case $out in *wbtest*) ok "仓库内显示分支" ;; *) bad "仓库内显示分支" ;; esac

# 干净仓库应是绿点，脏仓库应是橙点
case $out in *$'\e[38;5;114m'*) ok "干净仓库绿点" ;; *) bad "干净仓库绿点" ;; esac
: > "$repo/b.txt"
out_dirty=$(render)
rm -f "$repo/b.txt"
case $out_dirty in *$'\e[38;5;214m'*) ok "脏仓库橙点" ;; *) bad "脏仓库橙点" ;; esac

# ---- 4. 非仓库不显示 git 段 ----
out_plain=$( cd "$work" && bash -c 'source "$1"; __wb_prompt; printf "%s" "${PS1@P}"' _ "$prompt" 2>/dev/null )
case $out_plain in *wbtest*) bad "非仓库不应有分支" ;; *) ok "非仓库无 git 段" ;; esac

# ---- 5. 五种端点样式 ----
for mode in round round-right square round-left plain; do
    set_opt corners "$mode"
    install_quiet
    r=$(render)
    has_lc=0; has_rc=0
    case $r in *$'\ue0b6'*) has_lc=1 ;; esac
    case $r in *$'\ue0b4'*) has_rc=1 ;; esac
    has_bg=0
    case $r in *'48;5;'*) has_bg=1 ;; esac
    case $mode in
        round)       want_lc=1; want_rc=1; want_bg=1 ;;
        round-right) want_lc=0; want_rc=1; want_bg=1 ;;
        round-left)  want_lc=1; want_rc=0; want_bg=1 ;;
        square)      want_lc=0; want_rc=0; want_bg=1 ;;
        plain)       want_lc=0; want_rc=0; want_bg=0 ;;
    esac
    if (( has_lc == want_lc && has_rc == want_rc && has_bg == want_bg )); then
        ok "端点 $mode"
    else
        bad "端点 $mode (lc=$has_lc rc=$has_rc bg=$has_bg)"
    fi
done

# ---- 6. 布局 / 时间 / git 开关 ----
set_opt corners round
set_opt layout loose
install_quiet
r=$(render)
case $r in *$'\n\n'*) ok "宽松布局空一行" ;; *) bad "宽松布局空一行" ;; esac

set_opt layout compact
set_opt time off
install_quiet
r=$(render)
case $r in *'38;5;245m'*) bad "关闭时间后不应有时间色" ;; *) ok "关闭时间" ;; esac

set_opt time datetime
install_quiet
r=$(render)
case $r in *[0-9][0-9]-[0-9][0-9]' '[0-9][0-9]:[0-9][0-9]*) ok "日期时间格式" ;; *) bad "日期时间格式" ;; esac

set_opt git 0
install_quiet
r=$(render)
case $r in *wbtest*) bad "关闭 git 后不应显示分支" ;; *) ok "关闭 git" ;; esac
set_opt git 1

# ---- 6b. 非 UTF-8 locale 自动降级 ----
r_c=$(env -u LC_ALL LANG=C bash -c 'source "$1"; __wb_prompt; printf "%s" "${PS1@P}"' _ "$prompt" 2>/dev/null)
high=$(printf '%s' "$r_c" | LC_ALL=C tr -d '\000-\177' | wc -c)
if [ "$high" -eq 0 ]; then
    ok "LANG=C 降级为纯 ASCII"
else
    bad "LANG=C 仍有 $high 个非 ASCII 字节"
fi
case $r_c in
    *E0B6*|*E0B4*|*●*) bad "LANG=C 字形未降级" ;;
    *) ok "LANG=C 无字形残留" ;;
esac

# ---- 6c. 退出码段 ----
set_opt status 1
install_quiet
r_ok=$(cd "$repo" && bash -c 'source "$1"; true; __wb_status; __wb_prompt; printf "%s" "${PS1@P}"' _ "$prompt" 2>/dev/null)
case $r_ok in
    *$'\e[38;5;114m✓'*) ok "退出码 0 → 绿色对号" ;;
    *) bad "退出码 0 → 绿色对号" ;;
esac
r_bad=$(cd "$repo" && bash -c 'source "$1"; (exit 7); __wb_status; __wb_prompt; printf "%s" "${PS1@P}"' _ "$prompt" 2>/dev/null)
case $r_bad in
    *$'\e[38;5;196m7'*) ok "退出码 7 → 红色数字" ;;
    *) bad "退出码 7 → 红色数字" ;;
esac

set_opt status 0
install_quiet
r_off=$(cd "$repo" && bash -c 'source "$1"; (exit 7); __wb_status; __wb_prompt; printf "%s" "${PS1@P}"' _ "$prompt" 2>/dev/null)
case $r_off in
    *'38;5;196m'*|*'✓'*) bad "关闭退出码后不应显示" ;;
    *) ok "关闭退出码" ;;
esac
set_opt status 1
install_quiet

# C locale 下对号降级为 ASCII
r_cok=$(cd "$repo" && env -u LC_ALL LANG=C bash -c 'source "$1"; true; __wb_status; __wb_prompt; printf "%s" "${PS1@P}"' _ "$prompt" 2>/dev/null)
case $r_cok in
    *'38;5;114mok'*) ok "LANG=C 对号降级为 ok" ;;
    *) bad "LANG=C 对号降级为 ok" ;;
esac

# ---- 7. logo 开关 ----
set_opt logo off
install_quiet
r=$(render)
case $r in *$'\uf303'*) bad "关闭 logo 后不应有 arch 字形" ;; *) ok "关闭 logo" ;; esac
set_opt logo arch
install_quiet
r=$(render)
case $r in *$'\uf303'*) ok "手动指定 arch" ;; *) bad "手动指定 arch" ;; esac
set_opt logo auto

# ---- 8. 幂等 ----
install_quiet
install_quiet
n=$(grep -c '>>> wonderful-bash prompt >>>' "$rc")
if [ "$n" -eq 1 ]; then ok "重复安装只有一块"; else bad "重复安装块数=$n"; fi
check "重复 source 不重复注册" bash -c 'PS1="$ "; source "$1"; source "$1"; [ "$PROMPT_COMMAND" = "__wb_status; __wb_prompt" ]' _ "$prompt"

check "钩子顺序：捕获在前、渲染在后" bash -c '
    PS1="$ "
    PROMPT_COMMAND="echo legacy"
    source "$1"
    [ "$PROMPT_COMMAND" = "__wb_status; echo legacy; __wb_prompt" ]' _ "$prompt"

check "旧提示符函数不会覆盖新提示符" bash -c '
    PS1="$ "
    __set_prompt() { PS1="legacy$ "; }
    PROMPT_COMMAND="__set_prompt"
    source "$1"
    eval "$PROMPT_COMMAND"
    case $PS1 in *"38;5;"*) exit 0 ;; *) exit 1 ;; esac' _ "$prompt"

check "数组形式 PROMPT_COMMAND 重排" bash -c '
    PS1="$ "
    PROMPT_COMMAND=("__wb_prompt" "echo legacy")
    source "$1"
    [ "${PROMPT_COMMAND[0]}" = "__wb_status" ] &&
    [ "${PROMPT_COMMAND[1]}" = "echo legacy" ] &&
    [ "${PROMPT_COMMAND[-1]}" = "__wb_prompt" ]' _ "$prompt"

# ---- 9. 卸载 ----
"$root/install.sh" --uninstall --bashrc "$rc" >/dev/null 2>&1
check "卸载删除 prompt.sh" test ! -e "$prompt"
check "卸载删除注册块" bash -c '! grep -q "wonderful-bash prompt" "$1"' _ "$rc"

printf '\n'
if (( fail )); then
    echo "有失败项"
    exit 1
fi
echo "全部通过"
