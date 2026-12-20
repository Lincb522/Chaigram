# Chaigram Lab 2.0 · 集成源码

独立开发客户端，Bundle ID `zijiu.chaigram.lab`，URL Scheme `chaigramlab`。没有复制 1.0 的账户、会话、数据库或签名信息。主目标仍名为 Telegram，供 Bazel 寻址。

## 来源和变更

- 基于 [Telegram-iOS 13.5](https://github.com/TelegramMessenger/Telegram-iOS/tree/4334a025cfdfcbf10ed5d98d5f07914797e7c19f)。保留上游源码、依赖版本与构建方式。
- 移植自 [Regram / Reza 13.5](https://github.com/RegramDev/Regram-ios/tree/3ffacdbd3d0928edcec38e1d123654491c525ba6) 的设置搜索、消息操作、书签与标签、翻译与语音、媒体、通知、网络与文件传输策略、字体、过滤规则、本地 ReSieve 模型等。Reza/ 及 submodules/ 中相应原作由各自贡献者创作，保留原有署名、第三方字体和模型许可；本分支非 Telegram 或 Regram 官方发行版。上游调试检查器 FLEX、自签名安装更新链及幽灵模式未接入，未使用其发布账户、外部配置或 CI。
- 保留 26044 自有品牌和 2.0 独立身份。欢迎、设置、锁屏、主图标使用 Chaigram。28 套备选图标与默认图标分离；12 个应用徽章资源。功能图标包完整保留 270 个原件，用 156 个图形匹配 512 个上游资源名，使用原尺寸和主题着色；其余图标走原生回退。仅确实替换图形的主 Tab 不再用原动画覆盖。
- 经典日间、日间和夜间的色板支持 11 套气泡及 3 种轮廓。选中内置色板后，在同一页点「自定义气泡颜色」，可以分别调整发出和收到的消息底色与文字颜色。预览后保存，取消不改动，恢复仅影响当前预设和明暗模式。保留中性、自定义、渐变与云主题。
- 列表静音角标、归档汇总与分组数字使用 Lab 规则；普通文字双击的回复/关闭优先于通用双击动作。默认沿用消息双击动作。没有通过自动标记已读来清角标。
- 新建聊天文件夹时，本地按根列表最近 512 项的群类型和缓存简介建议分类，应用仅填预览，需自行保存。启用并配置消息总结服务后，可手选 1–4 个允许的公开群/频道，核对服务域名和待发送的名称、简介再执行 AI 归类。响应只接受等长白名单标签；不发送聊天历史、私信或本机账号 ID。其他翻译、语音、摘要功能按各自提供商工作，离线验证未调用线上服务。

- 「更多设置」和全局设置搜索共用原有跳转地址，按功能名和关键词查找；重复的结果副标题不再显示。双击文字可跟随消息双击设置、回复或关闭。

## 构建与验证

在含 14 个固定 Git 子模块的检出根目录执行：

```sh
python3 -B ChaigramLab/project.py --check
python3 -B ChaigramLab/project.py
```

工具链版本见 versions.json。入口不会主动关闭或打开 Xcode；Xcode 版本不符时在下载 Bazel 之前退出。默认生成无扩展、无签名、无登录凭据的模拟器工程，输入独立存放在 build-input 下。需要测试登录时，用 `python3 -B ChaigramLab/project.py --api-source /absolute/private/path/development.json`，文件置于仓库外，仅提取开发者自己的 api_id 和 api_hash，并按 0600 独占写入本地配置；不复制该文件的其他字段。不要把私有配置加入源代码。更换凭据请先检查并自行处理旧的本地配置。签名、真实登录、推送、账号同步、AI 服务和真机视觉验收另行进行。

### 仅生成工程（可选）

Intel Mac 需使用 [Bazel 9.2.0 官方发行版](https://github.com/bazelbuild/bazel/releases/tag/9.2.0) 中的 bazel-9.2.0-darwin-x86_64，授予执行权限后放在 build-input/ 下，或用 --bazel 指定绝对路径。脚本会先校验对应 CPU 的 SHA-256。Apple Silicon 默认仍用上游解析。Xcode 与 versions.json 不同且只需要工程索引时，可显式执行：

    python3 -B ChaigramLab/project.py --compatible-project --check
    python3 -B ChaigramLab/project.py --compatible-project

仅限无登录配置。不会更改系统的 Xcode 选择或工程版本锁，生成工程不代表整包已编译、签名或可安装。

### 克隆、更新与登录测试

从本仓库检出，每次切换源码版本后，执行以下命令以匹配依赖。

    git submodule sync --recursive
    git submodule update --init --recursive --jobs 6
    git submodule status --recursive

前缀为空格表示依赖与锁定提交一致。前缀为 `-` 表示未初始化，`+` 表示版本不匹配。不要用 `git submodule update --remote` 替代上述命令。

请将自己的 Telegram 开发者 JSON 放在本地私有目录中，限制其他用户读取，并从工程目录执行以下命令。

    python3 -B ChaigramLab/project.py --api-source "$HOME/.config/chaigram/development.json"

登录测试使用单独的 `build-input/chaigram-lab-login.json`。脚本会拒绝覆盖内容不一致的配置。不要把 `build-input/`、签名材料或包含这些配置的编译日志提交到仓库。Xcode 兼容模式只支持无登录配置。
