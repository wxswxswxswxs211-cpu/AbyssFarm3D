# 北岸 · 站前街 12 号商店

[最新源码包 · 183 项](handoff/NorthLab-183.zip) · [历史还原包 · 108 项](handoff/NorthLab-108.zip) · [原始退出警告](handoff/verify-108.txt) · [交接说明](../../docs/北岸开发计划与AI交接.md)

包内不含 art。以下本机截图路径只在原目录结构中有效。请勿用历史包覆盖当前源码。

独立交互审核，2026-12-17。用本机的 Godot 4.8 Forward+ 运行。原有 v0.8、主工程场景和存档保持原样。

[从街上开始](../../../AbyssFarm3D_AssetReview/NorthLab/启动审核.cmd) · [直接看背包](../../../AbyssFarm3D_AssetReview/NorthLab/预览背包.cmd) · [素材清单与待办](素材与问题.md)

| 画面 | 可以检查的内容 |
| --- | --- |
| [站前街](../../../AbyssFarm3D_AssetReview/NorthLab/proof/street.jpg) · [转向](../../../AbyssFarm3D_AssetReview/NorthLab/proof/turn.jpg) · [进店](../../../AbyssFarm3D_AssetReview/NorthLab/proof/loot.jpg) | 左上角留空。左下角箭头朝前，N 指向北，商店、水井和车站用不同图标标出。进入商店拉近地图。生命、体力、水分和饱腹依次以心形、闪电、水滴和苹果显示。 |
| [物品](../../../AbyssFarm3D_AssetReview/NorthLab/proof/bag.jpg) · [任务](../../../AbyssFarm3D_AssetReview/NorthLab/proof/tasks.jpg) | Tab 切换。左侧切换附近和任务，中间拖动人物旋转，下方可放入手持物。右侧有十个穿戴位和三组可折叠容量。左下角展开四项数值。 |
| [暂停](../../../AbyssFarm3D_AssetReview/NorthLab/proof/pause.jpg) · [近看人物](../../../AbyssFarm3D_AssetReview/NorthLab/proof/face.jpg) | Esc 暂停，F5 保存，F9 读取。O 近看，H 切换人物，J 发型，T 换装，6/7/8 改下颌、眉眼和鼻形。取得剪刀后用 K 修剪。 |
| [开罐](../../../AbyssFarm3D_AssetReview/NorthLab/proof/opener.jpg) · [取水](../../../AbyssFarm3D_AssetReview/NorthLab/proof/well.jpg) · [饮水](../../../AbyssFarm3D_AssetReview/NorthLab/proof/drink.jpg) · [营火](../../../AbyssFarm3D_AssetReview/NorthLab/proof/fire.jpg) | 审核动作、道具位置和光照。V 切换视角，N 切换昼夜，P 切换场景滤镜。 |

## 试玩路线

1. WASD 移动，Shift 跑，空格跳。对准商店门按 E，进店从桌上拿一罐食物和一双手套。站到后墙的木柜前按 E，拿出开罐器和水壶。
2. Tab 打开背包。把手套拖到手套槽。拖动物品分配到衣物格、手持区或五个快捷位。右键查看握持，双击使用，R 使用手持物。1 到 5 只切换手持，物品保留原格。开罐后长按左键进食。拾取桌上的地图后按 M 查看，C 蹲下，X 趴下。空快捷栏在街上自动隐藏。
3. 带空容器去门外右侧找蓝色水滴。对准压水井按 E，取水后使用容器喝水。空塑料瓶、玻璃瓶、水壶都能再装水。
4. 在灌木旁取长枝，B 折断，G 堆放或添柴，Y 点燃或熄灭。先在店里找打火机，或备好树皮和额外短枝。每根短枝提供 45 秒燃料。

## 保存与验证

启动脚本将用户目录重定向至本目录下的 local。街道、预装背包和自动检查分别使用 street_01.json、backpack.json、automated.json。预装背包从固定陈列开始，F9 可读取该入口上次手动保存的状态。

准备本地素材后，在独立审核目录运行 `启动审核.cmd --check`。本次 [183 项测试全部通过](handoff/verify-183.txt)。以下为上次的本机画面记录。[显卡运行记录](../../../AbyssFarm3D_AssetReview/NorthLab/proof/shots.log) 对应 22 张实机截图，含不同视角和交互阶段。照片由脚本选取机位，真人手感和其他分辨率尚未验收。

## 源码和素材

仓库中的 tools/north_lab 仅归档代码，目录带 .gdignore，主游戏不加载。实际审核工程位于 E:/codex/AbyssFarm3D_AssetReview/NorthLab。重建时在独立目录恢复本目录的脚本及 project.godot，保留同级的 BlenderPSX/tiles、F:/Chrome下载 下的原包和原始文件。新建 art、source、proof 并各放一个 .gdignore。请在独立副本中重建，保留已有 Blender 工程的手工修改。

在审核目录中运行 font.ps1 可从本地已校验的 source/fusion-pixel-12.zip 还原字库及许可。仅在缺少压缩包时从发布页下载。随后用 Blender 5.3.1 后台运行以下命令，最后在此目录运行 Godot 4.8 生成缩略图。程序可执行文件应使用本机路径。

```powershell
& $blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P bakery.py -- world kit actor
& $blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P street.py -P stump.py -P psx.py -P winter.py
& $godot --audio-driver Dummy --quit-after 480 -- --shots
```

界面使用 rohhsa 的 FREEPSXUI (1) 中 Skin05 的选区。背包采用玩家给出的布局，街道小地图和状态图标由 radar.gd 绘制。字体使用 TakWolf 的[缝合像素字体 12px 简体中文等宽版](https://github.com/TakWolf/fusion-pixel-font/releases/tag/2026.11.10)，正文 12 像素，重点文字 24 像素。授权文件见 art/OFL.txt 和 art/LICENSES。字库按项目加载，不改系统字体。
