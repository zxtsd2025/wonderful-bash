# wonderful-bash — Bash Pretty Prompt

用一条命令把 bash 的提示符换成带圆角色块、发行版图标、git 状态和时间的样式，**不换 shell、不换行编辑器**，只改 `PS1` 与一个 `PROMPT_COMMAND` 函数。

```
      zxtsd@archlinux   ~/code/wonderful-bash   master ●   14:32:07 $
  └─┬─┘  └─────┬──────┘   └───┬───┘  └────┬────┘  └──┬───┘ └┬┘
 发行版图标  用户@主机       当前路径     git 段     时间    提示符
```

## 特性

- **发行版图标**：按 `/etc/os-release` 的 `ID` 自动识别，内置 40+ 发行版字形，未知的回落成 Tux；也可手动指定或关闭。
- **端点样式**：胶囊状圆角 / 只有右侧圆 / 直角块 / 只有左侧圆 / 完全不用色块，五种。
- **git 段**：分支名 + 状态圆点，干净绿、有改动橙；detached HEAD 显示 `@<短 sha>`；不在仓库里整段消失，不留空位。
- **时间**：关闭 / `HH:MM` / `HH:MM:SS` / 日期+时间 / 12 小时制。
- **退出码**：上一条命令成功显示绿色 `✓`，失败显示红色退出码数字（`1`、`127`…）。
- **布局**：紧凑单行，或信息行 + 空行 + 提示符行（终端行高本身由字体决定，空行是 shell 唯一能做的“间距”）。
- **可重复配置**：选择记在 `~/.config/wonderful-bash/choices`，重跑 `-y` 即按上次配置重建；`--uninstall` 干净卸载。
- **界面语言**：安装器支持中英双语，按 locale 自动选择，也可 `WB_LANG=en` / `--lang en` 强制；纯英文环境全程不出现中文。
- **零运行时依赖**：生成的文件只用 bash 内建，不依赖本仓库，不依赖任何第三方命令。

## 依赖

| 项目 | 要求 |
|---|---|
| bash | ≥ 4.2（生成脚本用了 `$'\uXXXX'`）；预览需要 ≥ 4.4 |
| 终端 | 支持 256 色（`TERM=*256color`） |
| 字体 | 任何一个 Nerd Font（如 `FiraCode Nerd Font`、`JetBrainsMono Nerd Font`） |

## 安装

```bash
git clone <仓库地址> wonderful-bash
cd wonderful-bash
./install.sh
```

装到一半会打印**实时预览**，确认后才写入。全程只动两个位置：

- `~/.config/wonderful-bash/`（生成的 `prompt.sh` 与 `choices`）
- `~/.bashrc` 里由 `# >>> wonderful-bash prompt >>>` / `# <<< wonderful-bash prompt <<<` 包住的 3 行注册块

`~/.bashrc` 修改前会备份成 `~/.bashrc.wonderful-bash.bak`。

`install.sh` 是自包含的，也可以直接管道运行：

```bash
bash <(curl -fsSL <仓库地址>/raw/master/install.sh)
```

## 选项

安装时问五组问题，回车即默认值。

### 1. 发行版图标

| 选项 | 说明 |
|---|---|
| 自动识别 | 读 `/etc/os-release` 的 `ID`，映射到 Nerd Font 字形，未知回落 Tux |
| 关闭 | 不显示图标色块 |
| 手动指定 | 输入发行版 ID（`arch`、`ubuntu`、`fedora`、`opensuse-tumbleweed`…） |

支持的 ID：`arch` `archcraft` `archlabs` `arcolinux` `artix` `cachyos` `endeavouros` `garuda` `manjaro` `ubuntu` `debian` `linuxmint` `pop` `elementary` `zorin` `kali` `parrot` `deepin` `mx` `devuan` `alpine` `void` `gentoo` `nixos` `fedora` `centos` `rhel` `rocky` `almalinux` `opensuse-tumbleweed` `opensuse-leap` `opensuse` `solus` `slackware` `mageia` `raspbian` `freebsd` `openbsd` `guix` `openwrt` `tails` `qubes`，其余落 `tux`。字形码位取自 Nerd Fonts 3.5 的 `glyphnames.json`。

### 2. 端点样式

| 选项 | 左侧 | 右侧 | 效果 |
|---|---|---|---|
| 全部圆角 | 圆 | 圆 | `( arch )` `( user@host )` |
| 后圆角 | 直 | 圆 | `[ arch )` `[ user@host )` |
| 全部尖角 | 直 | 直 | `[ arch ]` `[ user@host ]` |
| 后尖角 | 圆 | 直 | `( arch ]` `( user@host ]` |
| 没有特殊角 | — | — | 纯文字着色，不画底色块 |

前四种用色块铺底，端点靠 Powerline 半圆字形 `\ue0b6` / `\ue0b4` 伪装成圆角；最后一种连底色都不要，退化成彩色文字，兼容性最好。

### 3. Git 状态

开或关。开启后每画一次提示符调用两次 `git`（`symbolic-ref` + `status --porcelain`），超大仓库或网络盘上会拖慢；在意性能就关掉，或把生成文件里 `__wb_git` 的 `status --porcelain` 改成 `status --porcelain -uno`（不统计未跟踪文件）。

### 4. 时间

| 选项 | PS1 转义 | 示例 |
|---|---|---|
| 关闭 | — | — |
| 24 小时 HH:MM | `\A` | `14:32` |
| 24 小时 HH:MM:SS | `\t` | `14:32:07` |
| 日期 + 时间 | `\D{%m-%d %H:%M}` | `12-12 14:32` |
| 12 小时制 | `\@` | `02:32 PM` |

时间在每次显示提示符时重新求值，不是启动时定格的。

### 5. 布局

- **紧凑**：所有段一行，适合小窗口。
- **宽松**：第一行放图标、主机、路径、git、时间、退出码，第二行**空一行**，第三行才是提示符——命令输出和提示符之间因此有可见间隔，长命令也更清爽。

终端行高（字体 leading）由终端/字体设置决定，shell 改不了；空行是提示符层面唯一能做的"行间距"。

### 6. 退出码

开或关。开启时提示符最后一段显示上一条命令的结果：成功是绿色对号 `✓`，失败是红色的退出码数字（如 `1`、`127`）；关闭则整段消失，不留空位。

`$?` 是在 `PROMPT_COMMAND` **第一条命令的入口**捕获的（`__wb_prompt` 的第一行），所以不会被提示符内部调用的 `git`、`sed` 等命令覆盖。bash 的 `$?` 只保留最近一条命令，非交互场景（如脚本里直接调 `__wb_prompt`）也会照实读取。

非 UTF-8 locale 下 `✓` 会退化成 `ok`，避免多字节字符被终端解坏。

## 语言 / Language

安装器按 `LC_ALL` → `LC_MESSAGES` → `LANG` 的顺序判断界面语言：命中 `zh*` 用中文，其余（`C`、`C.UTF-8`、`en_US.UTF-8`…）用英文，没设置时也默认英文。也可以强制：

```bash
WB_LANG=en ./install.sh       # 或 ./install.sh --lang en
WB_LANG=zh ./install.sh       # 或 ./install.sh --lang zh
```

英文界面除 `✓` / `✗` 两个符号外不输出非 ASCII 字符，缺中文字体不会出现方块或乱码。

生成的 `prompt.sh` 注释统一用英文，任何 locale 下都能正常阅读。当 locale 不是 UTF-8（例如 `LANG=C`）时，提示符会自动放弃 Nerd Font 字形和 Powerline 圆角，退化成纯文字、git 圆点换成 `*`——bash 在非 UTF-8 locale 下会把多字节字形渲染成 `zxtsdE0B6` 这类乱码，降级就是为这个场景准备的。

## 安装后

```
~/.config/wonderful-bash/
├── prompt.sh     # 生成出来的全部逻辑，可直接编辑
└── choices       # 本次选择，重装时的默认值
```

`~/.bashrc` 末尾：

```bash
# >>> wonderful-bash prompt >>>
[ -r /home/you/.config/wonderful-bash/prompt.sh ] && . /home/you/.config/wonderful-bash/prompt.sh
# <<< wonderful-bash prompt <<<
```

### 改配色

编辑 `prompt.sh` 顶部的调色板，256 色索引：

```bash
__wb_c_logo_bg=31     # 图标块背景（Arch 蓝）
__wb_c_user_bg=237    # user@host 块背景
__wb_c_git_bg=60      # git 块背景
__wb_c_path_fg=39     # 路径前景
__wb_c_time_fg=245    # 时间前景
__wb_c_dot_clean=114  # 干净仓库的圆点
__wb_c_dot_dirty=214  # 有改动时的圆点
__wb_c_status_ok=114  # 上一条命令成功的对号
__wb_c_status_bad=196 # 失败时的退出码
```

改完 `source ~/.bashrc` 生效。（下次跑 `install.sh` 会重新生成、覆盖手工改动，想保留就先改 `install.sh` 里的模板。）

### 换选项

```bash
./install.sh          # 交互式重选，默认值来自 choices
./install.sh -y       # 直接按 choices 重建（比如手工改过 choices）
```

也可以只改 `~/.config/wonderful-bash/choices` 再 `install.sh -y`：

```bash
logo=auto
corners=round
git=1
time=hms
layout=compact
status=1
```

### 卸载

```bash
./install.sh --uninstall
```

删除 `~/.config/wonderful-bash/` 并移除 bashrc 里的注册块，`~/.bashrc.wonderful-bash.bak` 保留。

## 兼容性与已知限制

- 只在 **bash** 下工作（用了 `$'\uXXXX'`、`PROMPT_COMMAND`、`${PS1@P}` 预览）；zsh / fish 不适用。
- 视觉依赖 **Nerd Font** 与 **256 色**，在 `TERM=dumb` 或没打补丁的字体下会退化成方块或丢色（字体无法探测，所以不做自动降级）。
- **非 UTF-8 locale**（`LANG=C` / `POSIX`）下会自动降级：不画字形和圆角，只保留彩色文字，避免 bash 把多字节字符解成乱码。
- 圆角字形的渲染对行高敏感，某些终端/字体下会被裁掉一点，调大行距即可。
- 如果 `~/.bashrc` 里还留着**别的提示符实现**（常见是 `__set_prompt` 之类的函数，或直接 `PS1=...`），它们会在 `PROMPT_COMMAND` 里和本项目抢 PS1，**后执行的赢**。装本项目前建议先删掉旧的那套，否则会出现"功能不生效、提示符时好时坏"。
- `PROMPT_COMMAND` 的位置固定为「状态捕获在最前、提示符渲染在最后」：`__wb_status; <你原有的钩子>; __wb_prompt`。所以别的钩子即使中途改了 PS1，也会被最后写入的我们覆盖；重复 `source` 不会产生重复条目，bash 5.1+ 的数组形式同样支持。
- `source ~/.bashrc` 只能重新定义函数，**删不掉当前 shell 里已经存在的旧钩子**。清理完旧提示符后：新开终端一定正常；旧终端里再 `source` 一次也会生效（因为渲染在最后），否则执行 `exec bash`。
- 提示符里的颜色转义全部在**赋值 PS1 时**就拼成字面量，`\[ \]` 在，所以长命令换行时 readline 的行宽计算正确，不会出现提示符错位。
- 路径段用 `\w`，家目录显示为 `~`。

## 原理（改代码前值得看一眼）

三件事决定了它的写法：

1. **`\[ \]` 必须留在 PS1 字面量里。** 如果先把 `\[\e[31m\]` 存进变量，再用 `${VAR}` 注入 PS1，bash 只做参数展开、不会二次解码，结果会原样打印 `\[\e[31m\]`。所以 `__wb_seg` 是在拼接 PS1 的字符串里直接写入转义序列的。
2. **`$'\uf303'` 而不是 `\uf303`。** PS1 里的 `\u` 是“用户名”，`\uf303` 会被解析成用户名 + 字面量 `f303`。
3. **`\$` 只能出现在单引号里。** 双引号中 `\$` 会变成普通的 `$`，root 的提示符就不会显示 `#` 了。

## 测试

```bash
bash tests/smoke.sh
```

在临时 `HOME` 里跑完整安装流程，覆盖：五种端点样式、紧凑/宽松、时间格式、git 开关、退出码（成功/失败/关闭）、logo 开关、中英文界面切换、`LANG=C` 降级、重复安装幂等、重复 `source` 不重复注册、卸载。不接触你真实的 `~/.bashrc`。

## 附：补全增强（可选）

wonderful-bash 只管提示符。想要“补全菜单里高亮选中”的体验，readline 本身做不到，需要外部工具，例如：

```bash
# ~/.inputrc —— Tab 在候选间轮换（无高亮，readline 的极限）
set show-all-if-ambiguous on
set colored-stats on
set colored-completion-prefix on
"\t": menu-complete
"\e[Z": menu-complete-backward
```

```bash
# fzf-tab-completion —— 真正的可选中浮层
sudo pacman -S fzf
git clone --depth 1 https://github.com/lincheney/fzf-tab-completion.git ~/.local/share/fzf-tab-completion
echo 'source ~/.local/share/fzf-tab-completion/bash/fzf-bash-completion.sh
bind -x "\"\t\": fzf_bash_completion"' >> ~/.bashrc
```

安装器不碰这些，避免和你的既有配置打架。

两个常见误解：

- fzf 浮层里底部那个单独的 `>` 是 **fzf 自己的输入提示符**（默认 `FZF_TAB_COMPLETION_PROMPT='> '`），不是你的 shell 提示符丢了。想换掉它：`export FZF_TAB_COMPLETION_PROMPT='❯ '`。
- fzf 用 `--height` 小于 100% 时，某些终端上退出后提示符可能没重绘（与主题无关）。加 `export FZF_TMUX_HEIGHT=100%`，或在 `FZF_COMPLETION_OPTS` 里加 `--reverse` 可缓解。

## License

MIT，见 [LICENSE](LICENSE)。
