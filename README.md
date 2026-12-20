<p align="center">
  <img src="Reza/RGBranding/Images.xcassets/TelegramPreview.imageset/Chaigram.png" alt="Chaigram" width="96">
</p>

# Chaigram · 柴信

Chaigram Lab 是一个基于 Telegram‑iOS 的非官方 iPhone 和 iPad 客户端。本仓库发布 **Lab 2.0** 的源码，使用独立标识 `zijiu.chaigram.lab`。基于 TDLib 的 Chaigram 1.0 有独立的开发历史，本仓库不包含它的 TestFlight 构建源码。

## 主要功能

- **消息与会话**　支持书签、标签、消息过滤和双击操作。静音会话及归档汇总可隐藏角标，未读状态保持不变。
- **外观**　内置 11 套气泡配色、3 种轮廓，支持分别调整收发气泡及文字颜色。图标目录包含柴信图标与备用 App 图标。
- **分组与语言**　可以根据群名和已缓存的简介生成分组建议，预览后再保存。翻译、语音与可选的 AI 功能取决于各自服务和配置。

## 开始开发

先安装 Git、Python 3 及完整的 Xcode。项目锁定的工具链见 [versions.json](versions.json)，当前为 macOS 27、Xcode 27.1 和 Bazel 9.2.0。

```sh
git clone --recurse-submodules --jobs 6 https://github.com/Lincb522/Chaigram.git
cd Chaigram
python3 -B ChaigramLab/project.py --check
python3 -B ChaigramLab/project.py
```

默认脚本生成无登录、无签名、关闭扩展的模拟器工程。可在 Xcode 中打开 `Telegram/Telegram.xcodeproj`。主目标保留上游名称 `Telegram`。首次生成时需要联网下载构建依赖。

**已克隆但未拉取依赖**　请在仓库根目录执行 `git submodule update --init --recursive --jobs 6`。GitHub 的源码 ZIP 不含 14 个子模块的内容。

**Xcode 小版本不同**　仅需浏览代码时，可用 `python3 -B ChaigramLab/project.py --compatible-project --check` 检查环境，再去掉 `--check` 生成工程。此模式不验证整包编译或签名。

**登录测试**　请[申请自己的 Telegram API 凭据](https://core.telegram.org/api/obtaining_api_id)，将包含 `api_id`、`api_hash` 的 JSON 文件保存在仓库外。详见 [本地配置与构建说明](ChaigramLab/README.md)。真机运行需要自己的 App ID、App Group 和签名配置，推送需要对应的 APNs 环境。

## 反馈

请在 [Issues](https://github.com/Lincb522/Chaigram/issues) 中提供系统版本、设备型号、提交号和可复现的步骤。请遮住聊天内容、手机号和账号标识，勿上传密钥、登录文件或签名资料。

## 来源与许可

本项目独立维护，与 Telegram 和 Regram 无隶属关系。客户端代码按 [GNU GPL v2 或后续版本](LICENSE) 发布，另有声明的组件和资源沿用各自许可。详见 [来源、修改及第三方声明](NOTICE.md)。
