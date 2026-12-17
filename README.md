# 松弈 · PineChess 2.0

一款适用于 iOS 17 / iPadOS 17 及以上版本的离线棋类游戏。首页展示三种棋，点选即可开局或继续上次的进度。引擎与网络权重随应用一起安装，无需登录和联网。

| 游戏 | 本地引擎 | 棋盘与规则 |
| --- | --- | --- |
| [国际象棋](Previews/iPhone.png) | Stockfish 19 | 8 × 8，白方先行，支持王车易位、吃过路兵和升变 |
| [中国象棋](Previews/Xiangqi.png) | Pikafish | 9 × 10，红方先行，支持将死、困毙及重复局面裁定 |
| [五子棋](Previews/Gomoku.png) | Rapfi | 15 × 15 自由规则，黑方先行，双方无禁手，五颗及以上连珠获胜 |

[手机首页](Previews/Home.png) · [横屏首页](Previews/Landscape.png) · [新对局](Previews/Practice.png)

## 安装

**用 Xcode 安装或续签**（适用于 iPhone 和 iPad）

1. 在 Mac 上打开 `PineChess.xcodeproj`。连接并解锁设备。如果系统要求，请完成配对并开启开发者模式。
2. 在 PineChess 目标的 Signing & Capabilities 中保留自动签名，确认 Team 是自己的开发团队。工程预设了构建时使用的本机团队。换账号时请更改 Team，如标识符被占用，改用自己唯一的 Bundle Identifier。
3. 将运行设备设为目标 iPhone 或 iPad，按 ⌘R。如果 Xcode 提示注册设备，按其指引完成。后续续签时使用相同的团队和 Bundle Identifier 可保留应用身份。

**用现成的开发包安装**

本机交付目录 `Build/PineChess-2.0.ipa` 使用 Apple Development 签名，描述文件仅覆盖构建时已登记的两部 iPhone（17 Pro 和 18 Pro），有效期至北京时间 **2026 年 12 月 23 日 23:31**。使用 Xcode 的 Device Hub 或 Apple Configurator 安装到已登记的设备。新 iPad、其他设备或签名到期后请使用上面的 Xcode 方式重新签名。开发包包含设备注册信息，请谨慎保管。仓库不包含签名包。

参阅 Apple 的[真机运行说明](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices)和[开发设备安装说明](https://developer.apple.com/documentation/xcode/distributing-apps-to-your-development-devices)。

## 开始对弈

- 首次进入默认以启蒙难度对战 AI，玩家先手。点「新对局」可以选执子、随机分配、难度或同屏双人。双人模式可开启每步自动翻转。
- 两种象棋均可点选棋子再点落点，或直接拖动。国际象棋王车易位时移动王两格。兵到底线后可升变。中国象棋的棋谱使用「炮二平五」等中文记法。
- 五子棋轻点交叉点落子，也可按住滑动预览坐标，松手落子。红点标记上一手，获胜后会标出连线。占用点无法重复落子。
- 「提示」显示引擎推荐走法。「悔棋」在人机模式退回至上次玩家走棋前，在双人模式撤销一步。「棋谱」支持逐步复盘，实战局面保持不变。
- 点左上角返回首页。三种棋各有一个独立自动存档，保留 1.x 国际象棋存档及难度。新开局只会替换当前棋种的存档。双方时钟累计实际思考时间，打开面板、回到首页或切换至后台时暂停。
- 国际象棋三次重复或达到五十回合规则时自动判和。中国象棋按 Pikafish 的判定处理长将、长捉和六十回合规则。五子棋满盘未分胜负判和。

## 难度

「启蒙」以练习为主。每手约有 20% 的概率请求浅层引擎推荐，其余会随机走棋，优先尝试平静走法或在已有棋子附近落子。前十回合存在其他走法时会避开一步将死或连五。五子棋 AI 执黑时由 Rapfi 开局。轮到玩家有一步取胜机会时会提醒，提示使用大师档。

以下为各档的目标搜索参数。实际搜索时间与设备和局面有关。Pikafish 只使用深度和用时控制，Rapfi 的搜索深度下限设为 2。

| 难度 | Stockfish 技能 | Rapfi 强度 | 搜索深度 | 每步预算 |
| --- | ---: | ---: | ---: | ---: |
| 启蒙 | 偶尔使用 0 | 偶尔使用 0 | 1 | 80 ms |
| 入门 | 0 | 0 | 1 | 80 ms |
| 休闲 | 3 | 15 | 4 | 180 ms |
| 进阶 | 8 | 40 | 8 | 400 ms |
| 高手 | 14 | 70 | 14 | 850 ms |
| 大师 | 20 | 100 | 22 | 1800 ms |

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

测试包含三款引擎的真实搜索、六档难度、翻转后的交叉点映射、悔棋、过期搜索结果丢弃和三个存档互不覆盖。国际象棋与中国象棋包含开局合法局面计数，五子棋覆盖四个连线方向、长连、跨边界误判和重复落子。

## 引擎与许可

### 国际象棋

[Stockfish 19](https://github.com/official-stockfish/Stockfish/tree/edb0d9db6731067ec50ce619ff372b463bc4dd5d) 位于 `Vendor/Stockfish`。版权归 Stockfish 开发者所有，见 [AUTHORS](Vendor/Stockfish/AUTHORS) 及 [GPL v3](Vendor/Stockfish/Copying.txt)。本项目随包提供对应源码及完整许可文本。保留上游关于 Leela Chess Zero 训练数据的[致谢](Vendor/Stockfish/README.md#acknowledgements)。

2026-12-16 的嵌入适配修改了两处上游源码。苹果平台在 `src/shm.h` 使用引擎自带的进程内存储方式。`src/engine.h` 增加模型就绪检查，避免缺少模型时结束应用进程。`Bridge/Chess.cpp` 使用独立局面对象验证走法和生成标准棋谱，后台搜索通过单个引擎串行执行。

[官方 NNUE 模型](https://tests.stockfishchess.org/api/nn/nn-1a298aa575a0.nnue) 随工程储存在 `Assets` 中。SHA-256 为 `1a298aa575a085434d29027978dc36867fe9c5bcea9376654b7a8eba1e52dfc2`。


### 中国象棋

[Pikafish 2026-09-06](https://github.com/official-pikafish/Pikafish/releases/tag/Pikafish-2026-09-06) 的源码在 `Vendor/Pikafish`，见 [作者](Vendor/Pikafish/AUTHORS) 和 [GPL v3](Vendor/Pikafish/Copying.txt)。同版本发布包内的 [pikafish.nnue 许可](Vendor/Pikafish/NNUE-License.md) 单独适用，**未经许可不得将该权重用于商业用途**。

2026-12-17 的适配在苹果平台关闭共享内存并增加模型就绪检查。编译 Pikafish 和 `Bridge/Xiangqi.cpp` 时单独设置 `-DStockfish=Pikafish -DIS_64BIT`，避免符号与 Stockfish 冲突。走法、将军及裁定使用引擎，桥接层负责生成中文记谱。

### 五子棋

[Rapfi 250615](https://github.com/dotb1ue/rapfi/releases/tag/250615) 的源码在 `Vendor/Rapfi`，见 [作者](Vendor/Rapfi/AUTHORS) 与 [GPL v3](Vendor/Rapfi/Copying.txt)。[对应版本的网络权重](https://github.com/dhbloo/rapfi-networks/tree/918b757a129258e9e765f77fe17d507c2bb1a60b) 使用 [CC0](Vendor/Rapfi/Networks-CC0.txt)。

2026-12-17 的适配在 `search/searchthread.cpp` 中为单线程模式跳过等待后台线程的操作。`Bridge/Gomoku.cpp` 使用独立搜索栈、自由规则和 Mix9SVQ，检查神经网络评估器是否成功创建。落子合法性和胜负由 `Game/Variant.swift` 独立校验。三款引擎串行搜索，离开对局后释放当前引擎的搜索资源。

### 新增权重文件的 SHA-256

```text
7d13d73569a9b571ba0eb20cf1596247bc2a42738967e61afef6482b231e900e  Assets/pikafish.nnue
6bc0d1b0ff8e1d857f7f412923cd458f38f1a435087c91ae71fec3676c23ef62  Assets/mix9svqfreestyle_bsmix.bin.lz4
2fa08cb15cf240d9533548c3e011b03d46809f6858362e97ee873d0632aa2015  Assets/model210901.bin
```
