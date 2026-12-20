# 来源、修改及第三方声明

Chaigram Lab 2.0 是独立维护的第三方 Telegram 客户端。2026-12-20 整理并发布本源码快照。保留原作者、贡献者和各组件的版权及许可声明。

## 源码来源

- [Telegram‑iOS 13.5](https://github.com/TelegramMessenger/Telegram-iOS/tree/4334a025cfdfcbf10ed5d98d5f07914797e7c19f) 提供客户端、框架与 Bazel 构建系统。Telegram 在[应用源码页](https://telegram.org/apps#source-code)列出的 iOS 许可为 GNU GPL 第 2 版或后续版本。原构建说明保存在 [README.upstream.md](README.upstream.md)，其中官方签名文件和发布流程不随本仓库提供。
- [Regram / Reza 13.5](https://github.com/RegramDev/Regram-ios/tree/3ffacdbd3d0928edcec38e1d123654491c525ba6) 的贡献者提供了 `Reza/` 及相关集成，包括书签、标签、翻译、语音、过滤、字体和设置。移植范围见 [Chaigram Lab 说明](ChaigramLab/README.md)。
- Chaigram 维护者调整了客户端标识、品牌图标、气泡和主题、分组建议、消息手势、角标、设置搜索与构建兼容性。公开版还移除了发布配置和地图服务凭据，未配置时保留原始地点链接。

## 依赖与资源

- [.gitmodules](.gitmodules) 列出 14 个外部依赖。每个依赖由本仓库中的 Git 子模块条目锁定到相应提交，各依赖的使用和再分发遵循其自身许可。
- 字体来源见 [FONT-SOURCES.json](Reza/RGTypography/FONT-SOURCES.json) 和 [字体许可目录](Reza/RGTypography/Licenses)。模型资源见 [MiniRBT 许可](Reza/RGAdFilter/Resources/MiniRBT-LICENSE.txt) 和 [过滤模型说明](Reza/RGAdFilter/Training/README.md)。
- `third-party/`、`submodules/` 等目录中带有独立许可的源码、二进制及素材沿用其原有条款。项目许可不授予对第三方商标的权利。
