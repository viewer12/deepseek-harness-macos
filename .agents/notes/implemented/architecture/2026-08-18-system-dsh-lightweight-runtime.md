# Agent Note: 使用本机 DSH 的轻量原生 App

Status: implemented — 已切换为本机 DSH 并移除内置 Node/Runtime

## Problem

当前构建把 Node.js 可执行文件、完整 `@deepseek-ai/dsh` 包及其依赖复制进
`.app`。产物因此达到数百 MB，而且 App 内的 DSH 会和用户已经安装、更新和
配置的 DSH 形成第二套运行时。启动代码也固定依赖 bundle 内的
`Contents/MacOS/node` 与 `Contents/Resources/Runtime/dsh/lib/bin.js`，无法复用
本机 `dsh` 命令。

仓库自带的 `dsh-tool-session-relay` 又依赖“修改被打包 DSH 的依赖闭包”才能被
Host 解析；直接切换到系统 DSH 后继续显示这个开关会写入一个无法解析的插件
配置，并可能阻止 Host 启动。

## Decision

- 构建只编译并签名 Swift/AppKit App，不再查找、复制或校验 Node.js、DSH 与
  Runtime manifest。
- 启动时解析本机可执行的 `dsh`：优先使用 `DSH_EXECUTABLE`，其次搜索当前
  `PATH` 与 Homebrew、npm、pnpm、Volta、asdf/mise、nvm/fnm 的常见目录。运行
  时直接执行 `dsh web --host 127.0.0.1 --port 0`，并为 Finder 启动场景补全
  子进程 PATH。
- 未安装 DSH、指定路径无效或 Host 提前退出时，向原生界面返回可操作的中文
  错误，而不是笼统的网络错误；超时后终止子进程，避免孤儿 Host。
- 移除只适用于内置 Runtime 的 session-relay 打包与设置入口，并清理旧版本在
  App 专用 `cordis.patch.yml` 中写入的受管插件块。保留 relay 消息渲染兼容，
  以便用户自行安装兼容插件时仍可显示历史/实时消息。
- smoke 测试改为调用本机 DSH，CI 仍安装 DSH 作为测试依赖，但它不进入产物。
  README、架构说明和第三方声明同步改成轻量运行模式。

## Alternatives considered

- **继续内置 Node，只复用全局 DSH 包。** 否决：仍然携带一份 Node，且全局
  DSH 的入口脚本/依赖布局并不是稳定的 App bundle 接口，无法实现真正轻量。
- **通过登录 shell 执行 `command -v dsh`。** 否决：加载用户 shell 初始化文件
  有副作用、可能输出额外内容或卡住。显式搜索常见安装目录更确定，并保留
  `DSH_EXECUTABLE` 作为所有自定义安装方式的出口。
- **运行时修改用户的全局 DSH 安装以注入 session-relay。** 否决：App 不应
  改写包管理器管理的全局依赖，升级时也会丢失且可能破坏其他 DSH 客户端。
- **保留 session-relay 开关但要求用户另行安装插件。** 否决：开关无法可靠
  判断插件是否可解析，默认暴露会制造“看起来已启用、Host 实际无法启动”的
  坏状态。

## Consequences

- `.app` 不再包含内置 `node`、`Runtime/dsh`、Runtime manifest 或
  `node_modules`，构建也不需要 Node/DSH；运行机器必须自行安装 DSH。
- App 会从当前 PATH 与常见包管理器/版本管理器目录发现 `dsh`，特殊安装通过
  `DSH_EXECUTABLE` 兜底。Finder 不继承终端 PATH 时仍能覆盖常见安装方式。
- 缺少 DSH、覆盖路径无效、Host 超时和提前退出都有可操作的中文错误；超时会
  终止子进程，避免孤儿 Host。
- session-relay 不再随 App 分发，设置入口和 JS 包被移除；旧版写入 App 专用
  `cordis.patch.yml` 的受管块会在启动前清理。历史消息和外部兼容插件的 relay
  source 仍能渲染。
- 本机 DSH 升级可能带来 Host RPC 漂移；CI 的本机 runtime smoke 是主要预警。
  特殊安装布局无法穷举，必须使用显式覆盖。
- 新增 resolver/迁移单测，并更新 build、smoke、CI、中英文 README、架构说明
  与第三方声明。便携静态检查已通过；完整 macOS 编译、单测、构建和 smoke 由
  推送分支上的 macOS CI 执行。
