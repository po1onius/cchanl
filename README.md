# cchanl

这是一个 Guix channel，channel 名称空间为 `ch0r0ng`，主要收录 Wayland 桌面、终端和开发工具，以及 QQ、腾讯会议、Clash Verge 等 Linux 桌面程序的 Guix 包和服务定义。

仓库根目录包含 `.guix-channel`。其中的 channel 依赖声明了 [nonguix](https://gitlab.com/nonguix/nonguix)，因此使用 Chrome、QQ、腾讯会议等包时不需要另外复制它们的打包定义。部分包直接重新打包上游发布的二进制文件，具体许可和支持的系统以包定义为准。

## 添加 channel

在 `~/.config/guix/channels.scm` 中加入：

```scheme
(cons
 (channel
  (name 'ch0r0ng)
  (url "https://github.com/po1onius/cchanl")
  (branch "master"))
 %default-channels)
```

然后更新 Guix：

```sh
guix pull -C ~/.config/guix/channels.scm
```

更新完成后，可以直接按包名使用 channel 中的包：

```sh
guix install ghostty
guix install niri-git
guix install codex
```

如果只是检出仓库测试，不想先执行 `guix pull`，可以把仓库根目录作为额外的 Scheme 搜索路径：

```sh
guix build -L /path/to/cchanl ghostty
guix install -L /path/to/cchanl ghostty
```

其中 `/path/to/cchanl` 是包含 `.guix-channel` 和 `ch0r0ng/` 的仓库根目录。

## 包

公开包定义位于 `ch0r0ng/packages/`。可以使用 `guix search`、`guix show` 或 `guix build` 查看包的完整元数据。

| 包名 | 说明 |
| --- | --- |
| `google-chrome-stable-wayland` | 基于 nonguix Chrome stable 的 Wayland 版本，启动时默认使用 `--ozone-platform=wayland`。 |
| `clash-verge-rev-bin` | Clash Verge Rev 预编译 Linux 二进制包，当前只支持 `x86_64-linux`。配合下方的 `clash-verge-service-type` 使用特权 IPC 服务。 |
| `codex` | 从固定版本源码构建的 OpenAI Codex CLI，同时包含 Code Mode、voice host 和 Codex 使用的 bubblewrap。支持 `x86_64-linux` 和 `aarch64-linux`。 |
| `codex-bin` | OpenAI Codex CLI 的官方预编译发行包，包含 Code Mode host、exec server、voice runtime、ripgrep 和 bubblewrap 等运行时文件。支持 `x86_64-linux` 和 `aarch64-linux`。 |
| `rust-toolchain` | Rust 官方二进制工具链，固定稳定版清单；同时提供 stable/beta/nightly、项目工具链文件、组件与交叉目标选择。见 [Rust 工具链](docs/rustup.md)。 |
| `rattle` | 从源码自举的 [Rattle](https://github.com/anthropics/rattle) 编译器和标准库。仅支持具备 AVX2 的 `x86_64-linux`。见 [Rattle 构建与试用](#rattle)。 |
| `rattle-bin` | 使用 [po1onius/rattle-release](https://github.com/po1onius/rattle-release) 发布的 Rattle 二进制文件，从源码构建标准库。仅支持具备完整 x86-64-v3 指令集的 `x86_64-linux`。见 [Rattle 构建与试用](#rattle)。 |
| `guix-daemon-rattle` | 用 `rattle-bin` 从源码构建的实验性 [guix-daemon-rt](https://github.com/po1onius/guix-daemon-rt)，提供 `bin/guix-daemon` 和 FFI 假设清单。仅支持 x86-64-v3 Linux。 |
| `guix-with-rattle` | 标准 Guix 客户端及其支持文件，搭配 `guix-daemon-rattle`。用于[切换 Guix System 守护进程](#切换-guix-system-守护进程)。 |
| `antt` | 独立的 [AnTT](https://github.com/anthropics/rattle/tree/main/antt) 证明助手，提供 `antt`、`antt-core`、语言服务器和标准库。支持 `x86_64-linux`。见 [AnTT 使用说明](#antt)。 |
| `vscode` | 微软官方 VS Code 稳定版二进制包，提供 `code` 命令、桌面入口和 `vscode://` URL 处理器，保留官方扩展市场。支持 `x86_64-linux` 和 `aarch64-linux`。 |
| `vscode-fhs` | 为 VS Code 插件提供标准 Linux 加载器路径及常用运行库，适合直接使用 rust-analyzer 等插件自带的二进制。提供 `code` 和诊断命令 `vscode-fhs-run`。 |
| `dae-bin` | dae 的预编译包，提供基于 eBPF 的透明代理程序，当前只支持 `x86_64-linux`。 |
| `fcitx5-wetypex` | 用 Fcitx5 加载 macOS 微信输入法引擎，支持 `x86_64-linux`。首次使用时须通过 `fcitx5-wetypex-setup` 单独导入或下载官方运行时，再重启 Fcitx5 并添加 WeTypeX。 |
| `flclash-bin` | [FlClash](https://github.com/concord-net/FlClash) 官方 Linux 预编译包，包含 Flutter 桌面客户端和 Clash Meta 内核。提供 `x86_64-linux` 和 `aarch64-linux` 两种版本。 |
| `ghostty` | Ghostty GPU 加速终端，使用 GTK4/libadwaita，构建时离线填充 Zig 依赖缓存。 |
| `superlogical-rex` | Superlogical Rex 的 Linux 终端复用服务端和 CLI，提供 `rex`、`rex-open` 和 `xterm-rex` 终端描述。支持 `x86_64-linux`（需要 SSE4.2）和 `aarch64-linux`。 |
| `niri-git` | 从固定 Git commit 构建的 niri 主线版本，包含尚未进入稳定版的 PipeWire/SHM 屏幕采集回退。它属于预发布包，构建需要下载并处理大量 Rust crate。 |
| `qq` | 腾讯 QQ Linux 官方 `.deb` 二进制包，当前版本为 `3.2.36`，只支持 `x86_64-linux`。包装脚本会设置运行时库路径并关闭无法写入 `/gnu/store` 的自动更新。 |
| `sddm-astronaut-theme` | SDDM Astronaut Qt6 主题，当前版本为 `1.4`。需要 Qt6 版 SDDM，并建议把 `qtmultimedia` 放入系统 profile。 |
| `wemeet` | 腾讯会议 Linux 官方 `.deb` 二进制包，提供 `wemeet` 和 `wemeet-xwayland` 两个启动器，当前只支持 `x86_64-linux`。包含针对 Guix、Wayland 和 PipeWire 的运行时修补。 |
| `gcc-symlink` | 提供从 `cc` 到 `gcc` 的符号链接，适合需要 `cc` 命令的构建环境。 |
| `wemeet-shims` | 腾讯会议使用的 `LD_PRELOAD` 修补库，通常由 `wemeet` 自动依赖，不需要单独安装。 |

常用包的差异如下：

- `flclash-bin` 可用 `guix shell -L . flclash-bin -- flclash` 试用，或用 `guix install -L . flclash-bin` 安装。普通代理模式直接启动即可。需要 TUN 时请配置下方的 [FlClash 系统服务](#flclash-service-type)。客户端启动时会尝试将自己注册为 `clash://`、`clashmeta://` 和 `flclash://` 链接的默认处理程序。
- `superlogical-rex` 可用 `guix shell -L . superlogical-rex -- rex version` 试用，或用 `guix install -L . superlogical-rex` 安装。Guix 自带的 `rex` 包也提供 `bin/rex`，两者应放在不同的 profile 中。
- `vscode` 使用微软非自由许可的官方发行包。安装：`guix install -L . vscode`，启动：`code`；在 Scheme 配置中导入 `(ch0r0ng packages vscode)`。版本由 Guix 管理，升级时更新 channel 并执行 `guix upgrade vscode`。Wayland 会话可使用 `code --ozone-platform=wayland`。
- `vscode-fhs` 使用 bubblewrap 为 VS Code 及其子进程提供 `/lib64`、`/lib`、`/usr/bin` 等路径，以及 glibc、GCC 运行库、OpenSSL、zlib 和 libxcrypt。它沿用已有设置和插件，不需要设置 `rust-analyzer.server.path`。已安装普通版时，用 `guix package -L . -r vscode -i vscode-fhs` 替换（Guix Home 用户在配置中将 `vscode` 换成 `vscode-fhs`），然后完全退出已有 VS Code 再运行 `code`，避免连接到旧进程。此环境保留宿主目录的读写权限、网络和桌面会话，不是安全沙箱；需要内核允许非特权用户命名空间。仅支持本机架构，不能保证运行所有插件，Rust/Cargo 等语言工具链仍需另行安装。可用 `vscode-fhs-run /path/to/program --version` 测试插件程序。
- `codex` 是源码构建版本，构建时间较长，但依赖和构建过程由 Guix 管理；`codex-bin` 使用上游预编译发行包，安装更快。
- `niri-git` 跟随固定的 niri 主线 commit，不等同于 Guix 或 Rosenthal 中的稳定 `niri`。升级它时需要同时更新 niri、smithay 以及对应的 crate 输入表。
- `wemeet` 在 Wayland 会话中优先使用 `wemeet`；如果某些桌面环境兼容性较差，可以尝试 `wemeet-xwayland`。关于 niri 下屏幕共享的 PipeWire、SHM 和格式协商细节，见 [`docs/wemeet-screenshare.md`](docs/wemeet-screenshare.md)。
- `google-chrome-stable-wayland`、`qq` 和 `wemeet` 使用上游非自由软件或二进制发行包，请同时查看对应上游许可。

### Rattle

两个版本都提供 `bin/rattle`、标准库、文档和示例，同一 profile 中请只安装其中一个。Scheme 模块为 `(ch0r0ng packages rattle)`。在仓库根目录运行以下命令。

| 版本 | 构建 | 安装 | 临时试用 |
| --- | --- | --- | --- |
| 二进制版 | `guix build -L . rattle-bin` | `guix install -L . rattle-bin` | `guix shell -L . rattle-bin -- rattle --help` |
| 源码版 | `guix build -L . rattle` | `guix install -L . rattle` | `guix shell -L . rattle -- rattle --help` |

`rattle-bin` 直接使用[非官方发行版 v2026.12.22](https://github.com/po1onius/rattle-release/releases/tag/v2026.12.22) 的编译器，省去自举过程。版本号取自发布日期，发布者未核实编译器对应的上游提交。Guix 用该编译器从与源码版相同的源码构建标准库，并编译运行 `bank` 示例检查兼容性。

`rattle` 首次构建会用固定的 Rust nightly 工具链从源码编译 AnTT，再由 AnTT 引导 Rattle 自举，无需预装 Rust、Bazel 或 Rattle。构建会比对最后两轮优化产物，并用得到的编译器编译标准库。按[上游估算](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/README.md#building-from-source)，12 核机器需要约 4–6 小时和 32 GiB 内存，期间可能长时间没有新日志。

Rattle 处于研究预览阶段。包内的 `lib/rattle` 用于 `rattle build --unproved`，这种构建跳过证明，只适合试验可信源码。上游的完整证明流程还需要源码工作区和 Bazel。下面的 Bash 命令编译并运行随包提供的示例，输出末行应为 `total: 150.50`。使用二进制版时，将第一行换成 `prefix=$(guix build -L . rattle-bin)`。

```bash
prefix=$(guix build -L . rattle)
example=$prefix/share/doc/rattle/bank
work=$(mktemp -d)
"$prefix/bin/rattle" build --unproved --crate-name bank --output "$work/bank" \
  --library-crates core,os,access,heap,global,alloc,std \
  $(for c in core os access heap global alloc std; do echo "$c=$prefix/lib/rattle/$c.rti"; done) \
  "bank=$example/src/main.rt,core,std"
"$work/bank"
```

### AnTT

在仓库根目录运行 `guix install -L . antt` 安装，也可以用 `guix shell -L . antt -- antt help` 试用。Scheme 模块为 `(ch0r0ng packages antt)`。

AnTT 和 Rattle 共用固定的上游源码版本。Guix 用上游指定的 Rust nightly 和 Cargo 离线编译 `antt` 与 `antt-core`，无需自举 Rattle。运行这两个命令无需安装 Rust 或 Cargo。

编辑器的语言服务器命令为 `antt lsp --stdio`，适用于 `.antt` 和 `.core.antt` 文件。Rattle 的 `.rt` 文件不在其支持范围内。包内的 `share/antt/editors` 包含 TextMate 语法和 Tree-sitter 语法源码。

下面的命令先检查整个 `std` 库，再用 `antt-core` 复核加法交换律。单独检查 `Nat.antt` 时缓存只包含它导入的模块，因此这里传入库目录，并用独立的临时缓存保存结果。

```sh
prefix=$(guix build -L . antt)
cache=$(mktemp -d)
ANTT_CACHE_DIR="$cache" "$prefix/bin/antt" check "$prefix/share/antt/lib"
"$prefix/bin/antt-core" --show std.Nat.add_comm "$cache"
```

在自己的项目中使用标准库时，把 `antt-project.json` 中的 `mounts.std` 指向包内的 `share/antt/lib` 目录。其他移植库在 `share/antt/port`，入门指南在 `share/doc/antt/docs/primer.md`。

## 服务

服务定义位于 `ch0r0ng/services/`。下面的配置片段放入相应的 Guix System 或 Guix Home 配置文件后，记得导入对应模块。

### 切换 Guix System 守护进程

Guix System 的 `guix-service-type` 从同一个包中取用 `bin/guix` 和 `bin/guix-daemon`。在系统配置中选择 `guix-with-rattle` 即可沿用原服务。单独执行 `guix install` 不会切换 Shepherd 管理的进程。

当前固定[上游提交 b617d11](https://github.com/po1onius/guix-daemon-rt/tree/b617d112b3782f3cd685a877150d531f41f7e864)，使用 `rattle-bin`，无需自举编译器。请预留约 10 GiB 临时空间。编译器属于研究预览，预编译版的源码对应关系尚未核实，建议先在具备 x86-64-v3 的虚拟机或测试机上评估。

守护进程现在自行扫描 GC 活动根、签名和验证归档、下载固定输出并处理替代源。远程构建和局域网发现仍会调用 `guix offload` 和 `guix discover`。HTTPS 下载默认使用 `nss-certs` 提供的 CA 证书，使用私有 CA 时可通过 `SSL_CERT_DIR` 指定证书目录。

构建按上游规则验证用到的标准库代码，并检查守护进程的 Rattle 函数是否满足全局 `#![never_panics]` 和 `#![total]` 契约。常驻监听、阻塞 I/O 等标记为 `#[partial]` 的函数免除终止要求，仍需证明不会触发 panic。构建还会检查 MIR 类型和静态初始化，逐项核对 FFI 清单中的无 panic 假设，最后用独立的临时 store 测试安装后的程序。外部 C 实现、链接的库和镜像下载脚本 `src/mirrors.scm` 均在 Rattle 证明范围之外。

在仓库根目录构建并检查组合包。

```sh
prefix=$(guix build -L . guix-with-rattle)
"$prefix/bin/guix" --version
"$prefix/bin/guix-daemon" --version
cat "$prefix/share/guix/guix-daemon.axioms"
```

正式切换前，可以用上游的互操作测试让两个版本在临时 store 中轮流接管构建，检查签名归档、替代源、Git 下载和垃圾回收。下列命令沿用上面的 `prefix`。测试会在本机启动 `guix publish` 和 `git daemon`。

```sh
src=$(guix build -L . -S guix-daemon-rattle)
reference=$(guix build guix)
guix shell bash python git -- env GUIX="$prefix/bin/guix" python3 -B "$src/interop.py" \
  "$prefix/bin/guix-daemon" "$reference/bin/guix-daemon"
```

临时目录至少有 5 GiB 可用空间时，可在 `guix shell` 命令前加上 `RATTLE_TEST_LARGE=yes`，额外检查超过 4 GiB 的归档上传、摘要和垃圾回收。

在系统配置中导入模块，将以下 `modify-services` 用于 `operating-system` 的 `services` 字段。把 `%base-services` 换成当前的服务列表。如果已经修改过 `guix-service-type`，把 `(guix guix-with-rattle)` 合并到原来的 `guix-configuration` 中。组合包使用标准 `guix` 客户端，使用定制客户端时需先核对差异。

```scheme
(use-modules (gnu) (ch0r0ng packages guix))
(use-service-modules base)

(modify-services %base-services
  (guix-service-type config =>
    (guix-configuration
      (inherit config)
      (guix guix-with-rattle))))
```

先用 `guix system -L . build /etc/config.scm` 检查配置，按实际情况替换文件路径。切换前请等现有构建结束，备份 store、状态目录和签名配置，保持原有的构建用户组和权限模式。不要让两套服务同时管理系统 store。

确认后执行 `sudo "$(command -v guix)" system -L "$PWD" reconfigure /etc/config.scm` 并重启。运行一次 `guix build -d hello` 触发套接字激活，再用 `sudo herd status guix-daemon` 查看主进程 PID。用 `sudo readlink /proc/PID/exe` 核对实际路径中包含 `guix-daemon-rattle`。如需回退，从引导菜单启动切换前的系统代，再移除上述覆盖并重新配置系统。

### `home-awww-service-type`

这是 Guix Home 服务，用于在 Wayland 图形会话中启动 `awww-daemon`，并可在登录后设置初始壁纸。它依赖 `graphical-session`，通常需要和桌面环境提供的 Wayland session 服务一起使用。

```scheme
(use-modules (gnu home)
             (gnu home services)
             (gnu home services shepherd)
             (guix gexp)
             (ch0r0ng services awww))

(home-environment
 (services
  (cons
   (service home-awww-service-type
            (awww-configuration
             (wallpaper (local-file "/home/alice/Pictures/wallpaper.jpg"))))
   %base-home-services)))
```

`wallpaper` 可以是路径字符串，也可以是 `local-file` 等 file-like 对象。不设置它时只启动 daemon，由 awww 自己恢复缓存中的壁纸；`extra-options` 可用于向 `awww-daemon` 传递额外参数。

### `clash-verge-service-type`

这是 Guix System 服务，用 Shepherd 启动 Clash Verge Rev 的特权 IPC 服务。默认会创建 `clash-verge` 系统组、准备运行时目录，并把 GUI 包加入系统 profile。

```scheme
(use-modules (gnu)
             (ch0r0ng services clash-verge))

(operating-system
  ;; 其他 operating-system 字段略
  (services
   (cons
    (service clash-verge-service-type
             (clash-verge-configuration
              (install-gui? #t)
              (auto-start? #t)
              (tun-mode? #t)))
    %base-services)))
```

主要选项：

- `package`：要运行的 `clash-verge-rev-bin` 包。
- `group`：访问服务 socket 的系统组，默认是 `clash-verge`。
- `install-gui?`：是否把 GUI 加入系统 profile，默认开启。
- `auto-start?` 默认开启。Shepherd 启动特权服务前，会为服务组中列出的用户准备 `/run/clash-verge/service/users/<UID>`。服务会按上次保存的运行状态恢复内核，无需先登录桌面。主动停止内核后，服务会保留停止状态。
- `tun-mode?` 默认关闭。开启后加载 `tun` 内核模块并配置网络 sysctl。特权服务负责运行受管内核，TUN 开关由 Clash Verge 配置控制。

需要使用 GUI 控制服务的桌面用户必须加入配置中的 `group`，例如把用户加入 `clash-verge` 后重新登录。启用 TUN 模式前也应确认系统内核支持 TUN 和相关网络能力。

### `flclash-service-type`

此 Guix System 服务会安装 `flclash-bin`、加载 `tun` 内核模块，并由 Shepherd 启动上游的 `FlClashHelperService`。助手常驻等待请求，单独启动助手不会接管流量。桌面客户端以普通用户身份运行，由助手按需启动和停止具有 root 权限的内核。只应授权一个可信的桌面用户，并使用可信的配置。

在系统配置中导入模块，把服务加入 `operating-system` 的 `services` 列表。将 `alice` 换成实际登录用户名。

```scheme
(use-modules (ch0r0ng services flclash))

(service flclash-service-type
         (flclash-configuration
          (user "alice")))
```

从 Clash Verge 迁移时，用上述服务替换 `clash-verge-service-type`，同时从用户的附加组中移除由旧服务创建的 `clash-verge` 组。新服务按 UID 授权，无需另建用户组。如果构建依赖旧代理，可以先用 `guix system build` 构建新配置。切换前在旧客户端中关闭 TUN 和系统代理并退出，避免两个内核同时修改路由。

1. 重新配置系统。使用本地 channel 时可运行 `sudo guix system reconfigure -L /path/to/cchanl /path/to/configuration.scm`。
2. 用 `sudo herd status flclash-helper` 确认助手已运行。若配置了 `(auto-start? #f)`，先执行 `sudo herd start flclash-helper`。
3. 以普通用户运行 `/run/current-system/profile/bin/flclash`，导入配置，在「网络 → 选项」中打开「虚拟网卡」，然后启动代理。无需在应用内安装 systemd 服务。

客户端和助手必须来自同一个 Guix store 路径。更新后若提示普通用户模式，先完全退出客户端，用 `sudo herd restart flclash-helper` 重启助手，再从系统 profile 启动客户端。可以查看 `/var/log/flclash-helper.log` 排查异常。助手会核对调用者 UID 和内核哈希。打包时将上游的 systemd 检测目录替换为 `/run/flclash/client`，未发现匹配助手时，启动器使用上游的只读模式，避免尝试修改 `/gnu/store` 下的程序权限。

### `dae-service-type`

这是 Guix System 服务，用 Shepherd 启动 `dae`，并挂载 `/sys/fs/bpf`。dae 的配置文件和资源目录可以显式指定：

```scheme
(use-modules (gnu)
             (ch0r0ng services networking))

(operating-system
  ;; 其他 operating-system 字段略
  (services
   (cons
    (service dae-service-type
             (dae-service-configuration
              (config-file "/etc/dae/config.dae")
              (assets-path "/var/lib/dae")
              (log-file "/var/log/dae.log")
              (auto-start? #t)))
    %base-services)))
```

`assets-path` 应包含 dae 所需的 `geoip.dat` 和 `geosite.dat`。如果不指定自定义目录，dae 会使用包内的资源目录。`config-file` 支持字符串或 file-like 对象；在系统服务中建议使用绝对路径。

## 在 Scheme 中直接引用

包和服务分别按下面的模块路径提供：

```scheme
(use-modules (ch0r0ng packages ghostty)
             (ch0r0ng services awww))
```

对应关系是：

```text
ch0r0ng/packages/ghostty.scm  -> (ch0r0ng packages ghostty)
ch0r0ng/services/awww.scm     -> (ch0r0ng services awww)
```

`ch0r0ng/build/` 和 `ch0r0ng/packages/*/crates.scm` 是构建辅助模块或固定依赖表，通常不需要在系统配置中直接引用。

## 本地构建和检查

在仓库根目录执行：

```sh
# 构建包
guix build -L . ghostty
guix build -L . niri-git

# 检查包元数据
guix show -L . wemeet

# 检查 channel 中的 Scheme 文件能否被加载
guix repl -L .
```

在 `guix repl` 中可以测试模块和公开变量：

```scheme
(use-modules (ch0r0ng packages ghostty))
ghostty
```

如果构建某个依赖 nonguix 的包时出现 `no code for module (nongnu ...)`，请确认使用的是包含 `.guix-channel` 的仓库根目录，并且 Guix 版本支持 channel dependencies；执行一次 `guix pull` 通常可以让 channel 依赖正确同步。

## 目录结构

```text
.
├── .guix-channel             # channel 元数据和 nonguix 依赖
├── ch0r0ng/
│   ├── build/                # 二进制包的构建阶段
│   ├── packages/             # 包定义
│   └── services/             # Guix System / Guix Home 服务
├── docs/                     # 使用和排错笔记
└── scripts/                  # 依赖表生成等维护脚本
```

## 许可和支持范围

本 channel 中的每个包沿用其包定义中的许可字段。QQ、腾讯会议和 Chrome 等包来自上游二进制发行版，使用前请确认你接受相应的上游许可条款。标记为预发布或 Git 版本的包可能随上游变化，建议在生产系统中固定 channel commit，并在更新后重新构建验证。
