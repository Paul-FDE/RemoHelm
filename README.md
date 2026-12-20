<img src="docs/RemoHelm.png" width="112" alt="银色遥控器与青色声波">

# 遥舵 · RemoHelm

用小米蓝牙遥控器控制 Mac。给普通按键分配单击、双击和长按动作，按住语音键把声音送到输入法。首版面向小米蓝牙遥控器 2 / 2 Pro，重点适配 RC003。免费，无需账号，无会员或自动更新。

**[下载最新版本](https://github.com/dpbingnet/RemoHelm/releases/latest)** · [使用说明](#开始使用) · [源码许可](LICENSE.md)

## 安装

需要 Apple 芯片的 Mac 和 macOS 14 或更高版本。初版供试用，实物遥控器和不同输入法的兼容性仍待验证。

1. 打开下载页，在 Assets 中选择文件名以 `macOS-arm64.zip` 结尾的应用包。Source code 是开发用源码。
2. 解压，将 RemoHelm.app 拖到“应用程序”，然后双击打开。中文系统显示“遥舵”。
3. 本版使用本地临时签名，未经 Apple 公证。如果系统无法验证开发者，请先核对来源和校验值。确认可信后，按 [Apple 的说明](https://support.apple.com/zh-cn/102445) 处理“隐私与安全性”中的“仍要打开”。如果提示含恶意软件或文件损坏，请停止安装。

可同时下载同名的 `.zip.sha256` 文件，在下载目录执行 `shasum -a 256 -c RemoHelm-0.0.1-macOS-arm64.zip.sha256`。校验值用于确认文件完整性。

## 开始使用

1. 先在 macOS 蓝牙设置中配对遥控器。在遥舵点“开始连接”。如果无线麦正在运行，点“切换到遥舵”并确认，原应用会退出，配置保留。重新打开无线麦时遥舵会暂停。两款应用分别保存设置。
2. 打开“权限”，按需允许蓝牙、输入监控和辅助功能。授权后点“重新检查”。若系统要求重启应用，先退出再重新打开。
3. **快捷键** 在“按键”里打开“启用自定义按键”，选单击、双击或长按。选择预设动作，或用“自定义快捷键”设置组合键。可先在空白文档中测试方向键、复制和粘贴。
4. **语音输入** 需要已有的 MiRemoteV 2ch 或兼容输入法支持的 [BlackHole 2ch](https://github.com/ExistentialAudio/BlackHole)。应用不捆绑驱动。遥舵与输入法要选同一设备和触发键。默认使用 Fn，也支持区分左右的 Command 或 Option。点进“输入测试”，按住语音键说话，松开后检查文字和按键释放情况。

遥舵负责传送声音与触发快捷键，语音识别由所选输入法完成。语音数据的处理取决于输入法的设置。遥舵关闭了录音与听写历史留存，本机诊断日志位于 `~/Library/Logs/RemoHelm/`。只有快捷键需求时，无需安装虚拟音频驱动。

## 更新与构建

在“关于”里点“在 GitHub 查看新版”，退出遥舵后用新版替换旧版。更新后系统可能要求重新授权。

在安装 Swift 6.2 或更高版本、macOS SDK 和 Python 3 的 Mac 上，从仓库根目录执行以下命令。

```sh
python3 tools/check.py
bash tools/package.sh "$HOME/Downloads"
```

检查脚本将同步的无参数测试转换为本机可执行检查，支持只安装 Command Line Tools 的开发环境。打包脚本生成当前架构的应用压缩包和 SHA-256 校验文件。

## 开源与致谢

本项目基于 [SayAll v1.9.21](https://github.com/HD838A/remote-mic-app/tree/v1.9.21) 独立修改，采用了 v2.0.22 的语音修饰键处理。感谢上游和 remote-bridge-hub 作者。图标由本项目代码独立绘制，未使用上游品牌图标或产品照片。本项目与小米及 SayAll 官方无隶属关系。

遵循 GPL-3.0-only，详情见 [修改说明](NOTICE.md)、[版权声明](COPYRIGHT.md) 和 [第三方说明](THIRD_PARTY_NOTICES.md)。
