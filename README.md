# 潮芽岛 · Tidebud Island

**0.5.5 Alpha** · Godot 4.8 · GDScript · CanvasItem Shader · Windows / macOS

一款以江南水墨画为灵感的单人放置农场游戏。从 25 格田开始，亲手照料每一株作物，或让栗团猫帮忙收割，把小岛放在桌面一角，看着四季般多变的天气掠过田间。

A single-player idle farming game inspired by Chinese ink paintings of Jiangnan. Start with 25 plots, tend each crop by hand, or let your cat help with the harvest while the island runs in a small window on your desktop.

![菱形田区与成熟作物 · Isometric fields and ripe crops](screenshots/zoom.png)

## 下载试玩 · Play the alpha

| 平台 · Platform | 下载 · Download | 运行方式 · How to play |
| --- | --- | --- |
| Windows x64 | [免安装版 · Portable](https://github.com/lucywang02262006-prog/Tidebud-Island/raw/refs/heads/playtest-0.5.5/Tidebud-0.5.5-Windows-x64.zip) | 解压后运行 `Tidebud.exe`。Extract the ZIP and launch `Tidebud.exe`. |
| Windows x64 | [安装版 · Installer](https://github.com/lucywang02262006-prog/Tidebud-Island/raw/refs/heads/playtest-0.5.5/Tidebud-0.5.5-Windows-Setup.zip) | 解压后运行 `Tidebud-Setup.exe`。Extract the ZIP and run `Tidebud-Setup.exe`. |
| macOS Universal | [应用程序 · App](https://github.com/lucywang02262006-prog/Tidebud-Island/raw/refs/heads/playtest-0.5.5/Tidebud-0.5.5-macOS.zip) | 解压后拖入“应用程序”。Extract the app and drag it into Applications. |

[校验值 · SHA-256](https://github.com/lucywang02262006-prog/Tidebud-Island/raw/refs/heads/playtest-0.5.5/SHA256SUMS.txt)　·　[全部下载与绘制包 · All downloads and art kits](https://github.com/lucywang02262006-prog/Tidebud-Island/tree/playtest-0.5.5)

试玩无需安装 Godot 或登录 Steam。Windows 免安装版已通过解压启动测试。macOS 版尚未公证或实机验证，系统可能阻止启动。

The builds run without the Godot editor or a Steam account. The Windows portable build passed an extraction and launch test. The macOS build is unnotarized and untested on a Mac. macOS may block it from launching.

## 从播种到收成 · From seed to harvest

按 **B** 打开背包，选择种子后连续点击空田播种。点击植株即可浇水或收割。成熟作物在收割前不会枯萎，想留作观赏时可以关闭自动收割。铲除收割后的枯株，有机会获得同级或高一级的种子。

Press **B** to open your bag, select a seed, then click empty plots to keep planting. Click a crop to water or harvest it. Ripe plants stay in the field until harvested, so you can turn off auto-harvest to keep a favorite on display. Clearing the remains may yield a seed of the same tier or one tier higher.

天气、时段和种子品质共同影响成熟时的变异。同一株萝卜可以兼有黄金的反光、水晶的切面和游走的雷纹。每株作物独立计重和定价，按品质排序时，同档内变异越多越靠前。

Weather, time of day and seed quality influence mutations at maturity. A single carrot can shimmer like gold, develop crystal facets and crackle with lightning. Each crop has its own weight and price. Sorting by quality puts crops with more mutations first within each tier.

| 图鉴组合预览 · Mutation preview | 作物背包 · Harvest inventory |
| --- | --- |
| ![十六种变异 · Sixteen mutations](screenshots/combined.png) | ![重量与售价 · Weight and price](screenshots/produce.png) |

## 自动化与陪伴模式 · Automation and companion mode

逐步解锁 9 块 5 × 5 田区，在田间铺路、围栅栏、建设施。每座岛都能独立设置灌溉、收割、铲除、补种、缺种购买、运输和出售。例如，开启补种但关闭缺种购买，就能让农场离线时只消耗已有种子。按 **M** 可切换到桌面陪伴模式。

Unlock nine 5 × 5 fields and place paths, fences and facilities between them. Each island has separate controls for irrigation, harvesting, clearing, replanting, seed purchases, transport and sales. Enable replanting and disable purchases to use only stored seeds while away. Press **M** to toggle desktop companion mode.

| 天气预报 · Weather forecast | 自动化开关 · Automation controls |
| --- | --- |
| ![雨天农场 · Farm in the rain](screenshots/rain.png) | ![设施与开关 · Facilities and switches](screenshots/automation.png) |

## 技术实现 · Engineering

| 模块 · Module | 中文 | English |
| --- | --- | --- |
| [时间模拟 · Simulation](game/src/farm.gd) | 在线与离线共用模拟逻辑。生长每 5 秒推进，设施每 10 秒运转，天气每 5 分钟变化。存档保留随机数状态，单次离线最多结算 24 小时。 | Live and offline play share the same simulation. Growth advances every 5 seconds, facilities run every 10 seconds and weather changes every 5 minutes. Saves retain the random generator state. Catch-up is capped at 24 hours per session. |
| [变异渲染 · Rendering](game/src/mutations.gdshader) | 16 位掩码记录变异组合。田地、背包和图鉴共用[绘制逻辑](game/src/world.gd)，着色器处理材质，GDScript 绘制光效和轮廓细节。 | A 16-bit mask encodes mutation combinations. Fields, inventory and journal share a [renderer](game/src/world.gd). The shader handles materials while GDScript draws highlights and silhouette details. |
| [交互 · Input](game/src/main.gd) | 把屏幕坐标映射到菱形网格，拖动地图时抑制点击，建设模式下才响应空地放置。 | Screen coordinates map to an isometric grid. Dragging suppresses clicks, and empty construction cells accept placement only in build mode. |
| [存档 · Saves](game/src/storage.gd) | 三个独立存档槽。写入临时文件并校验，保留上一版备份，按版本迁移旧数据。 | Each of the three slots uses a verified temporary write, a previous-save backup and versioned migrations. |
| [数据 · Data](game/data) | 植物、天气、宠物、设施、变异与经济参数分别放在 JSON 表中，模拟与界面分离。 | JSON tables define crops, weather, pets, facilities, mutations and economy parameters separately from the simulation and UI. |

## 从源码运行 · Run from source

使用 Godot 4.8 标准版导入 [game/project.godot](game/project.godot)，按 **F5** 运行。也可在仓库根目录执行以下命令。游戏支持简体中文、繁体中文和英语。

Import [game/project.godot](game/project.godot) in the standard Godot 4.8 editor and press **F5**, or run the commands below from the repository root. The game supports Simplified Chinese, Traditional Chinese and English.

```sh
godot --headless --path game --import
godot --path game
```

### 测试 · Tests

```sh
godot --headless --path game --script res://test.gd
godot --headless --path game --script res://flow.gd
```

0.5.5 通过 534 项逻辑检查及界面流程测试，覆盖离线结算、备份恢复、背包容量、品质排序与自动化。平衡测试对四档种子各模拟 10,000 株，记录变异、返种和平均售价。

Version 0.5.5 passed 534 logic checks and UI flow tests covering offline progress, backup recovery, inventory capacity, quality sorting and automation. Balance tests simulated 10,000 crops per seed tier across four tiers, tracking mutations, seed returns and average sale prices.

### 导出与资源 · Export and assets

导出 Windows 和 macOS 客户端需要匹配的 Godot 4.8 导出模板。若使用编辑器安装的模板，请清空导出预设中的自定义 Release 模板路径。详见[中文开发手册](docs/development.zh-CN.md)。[绘制模板](drawing-kit)和[制作工具](tools)随工程提供。

Desktop exports require matching Godot 4.8 export templates. Clear the custom Release template paths in the export presets to use templates installed through the editor. The repository includes [drawing templates](drawing-kit), [production tools](tools) and a [Chinese development guide](docs/development.zh-CN.md).

部分美术和音频使用生成式工具制作。Godot 及其第三方组件的许可见 [Godot License](game/GODOT_LICENSE.txt) 和 [Third-party notices](game/GODOT_COPYRIGHT.txt)。

Some artwork and audio were created with generative tools. See the [Godot license](game/GODOT_LICENSE.txt) and [third-party notices](game/GODOT_COPYRIGHT.txt) for engine and dependency licensing.
