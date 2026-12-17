# 国际象棋 · PineChess 1.1

适用于 iOS 17 / iPadOS 17 及以上版本。SwiftUI 绘制棋盘、棋子、头像和图标。Stockfish 19 与神经网络随应用一起安装，游戏无需联网或登录。

## 安装

**用 Xcode 安装或续签**（适用于 iPhone 和 iPad）

1. 在 Mac 上打开 `PineChess.xcodeproj`。连接并解锁设备。如果系统要求，请完成配对并开启开发者模式。
2. 在 PineChess 目标的 Signing & Capabilities 中保留自动签名，确认 Team 是自己的开发团队。工程预设了构建时使用的本机团队。换账号时请更改 Team，如标识符被占用，改用自己唯一的 Bundle Identifier。
3. 将运行设备设为目标 iPhone 或 iPad，按 ⌘R。如果 Xcode 提示注册设备，按其指引完成。后续续签时使用相同的团队和 Bundle Identifier 可保留应用身份。

**用现成的开发包安装**

交付目录 `Build/PineChess-1.1.ipa` 使用 Apple Development 签名，描述文件仅覆盖构建时已登记的两部 iPhone（17 Pro 和 18 Pro），有效期至北京时间 **2026 年 12 月 23 日 23:31**。使用 Xcode 的 Device Hub 或 Apple Configurator 安装到已登记的设备。新 iPad、其他设备或签名到期后请使用上面的 Xcode 方式重新签名。开发包包含设备注册信息，请谨慎保管。

参阅 Apple 的[真机运行说明](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices)和[开发设备安装说明](https://developer.apple.com/documentation/xcode/distributing-apps-to-your-development-devices)。

## 开始对弈

- 首次安装默认人机对弈，玩家执白，难度为启蒙。更新后原有对局继续采用原难度。点「新对局」可选执白、执黑或随机。双人模式在同一台设备上轮流操作，可选每步自动翻转。
- 点棋子再点落点，也能直接拖动。王车易位时把王移动两格。兵到达底线后可升变为后、车、象或马。
- 「提示」显示建议走法。「悔棋」在人机模式退回至上次玩家走棋前，在双人模式撤销一步。「棋谱」支持逐步复盘，不会修改实战局面。
- 双方时钟累计实际思考时间，不设超时。打开面板或切换到后台时暂停。单个本地存档自动保存当前对局，新开局会覆盖它。
- 将死、逼和、子力不足均会结束对局。休闲规则下三次重复和五十回合规则自动判和。
- 设置中提供松林、海湾、胡桃三套配色，可开关坐标、合法落点、落子音效和振动。

## 难度

点「新对局」→「人机对弈」→「启蒙」→「开始对局」。新手适合先执白练习。轮到你能一步将死对方时，名字下方会出现「可一步将死」，点「提示」可查看推荐走法。

「启蒙」从 Stockfish 生成的合法走法中选招。每步有 20% 的概率请求入门档引擎选招，约 53% 的概率优先走不将军、不吃子、不升变的棋，其余从合法走法中任选。前十回合只要有其他合法走法，启蒙 AI 会避开一步将死。之后仍可以正常将死。提示始终使用大师档。

原五档的引擎设置保持不变。实际用时与设备及局面相关。

| 难度 | Skill Level | 搜索深度上限 | 时间上限 |
| --- | ---: | ---: | ---: |
| 启蒙 | 偶尔使用 0 | 1 | 80 ms |
| 入门 | 0 | 1 | 80 ms |
| 休闲 | 3 | 4 | 180 ms |
| 进阶 | 8 | 8 | 400 ms |
| 高手 | 14 | 14 | 850 ms |
| 大师 | 20 | 22 | 1800 ms |

## 构建与验证

本工程使用 Xcode 27.2 构建。依赖都在目录内，包含生成应用所需的模型、图标、Swift 和 C++ 源码。用已配置好签名的 Mac 在此目录执行以下命令可重新生成 IPA。

```sh
xcodebuild -project PineChess.xcodeproj -scheme PineChess -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath .build/DerivedData build
bash Tools/package.sh
```

在 Apple 芯片 Mac 上，运行 `bash Tests/check.sh` 可编译原生引擎和逻辑测试，运行 `bash Tools/preview.sh` 可重新绘制图标和尺寸预览。预览来自 macOS 上的同一套 SwiftUI 视图，不含 iOS 系统状态栏。

- [新对局与启蒙选项](Previews/Practice.png)
- [手机预览](Previews/iPhone.png)
- [平板竖屏](Previews/iPad.png)
- [平板横屏](Previews/iPad-Landscape.png)

## 引擎与许可

[Stockfish 19](https://github.com/official-stockfish/Stockfish/tree/edb0d9db6731067ec50ce619ff372b463bc4dd5d) 位于 `Vendor/Stockfish`。版权归 Stockfish 开发者所有，见 [AUTHORS](Vendor/Stockfish/AUTHORS) 及 [GPL v3](Vendor/Stockfish/Copying.txt)。本项目随包提供对应源码及完整许可文本。保留上游关于 Leela Chess Zero 训练数据的[致谢](Vendor/Stockfish/README.md#acknowledgements)。

2026-12-16 的嵌入适配修改了两处上游源码。苹果平台在 `src/shm.h` 使用引擎自带的进程内存储方式。`src/engine.h` 增加模型就绪检查，避免缺少模型时结束应用进程。`Bridge/Chess.cpp` 使用独立局面对象验证走法和生成标准棋谱，后台搜索通过单个引擎串行执行。

[官方 NNUE 模型](https://tests.stockfishchess.org/api/nn/nn-1a298aa575a0.nnue) 随工程储存在 `Assets` 中。SHA-256 为 `1a298aa575a085434d29027978dc36867fe9c5bcea9376654b7a8eba1e52dfc2`。
