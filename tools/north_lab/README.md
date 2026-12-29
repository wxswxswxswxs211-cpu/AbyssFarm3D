# TISHINA · 站前街 12 号商店

## P4B · 东街服装店、两户住宅与院子

启动 **Quay_Preview.cmd**，往前约 30 米，左侧 55 号服装店可拿挂衣、开抽屉。对准物品按 **F**。沿街往回走到 56 号门洞，楼道两侧是家庭住宅和电器维修户，通道尽头是后院。开放范围为首层。

启动 **Port_Preview.cmd**，按 **F4** 比较 14 号诊所、16 号食品店和 18 号住宅。预览使用独立配置。

新增脚本 verify_arcade.gd 和 verify_court.gd。在独立空配置用 `--headless -s verify_court.gd -- --quay`，另一项替换脚本名即可。

## P4A · 车内空间与送货

运行 **Quay_Preview.cmd**，在驾驶位按 Tab，或下车按 F 开尾门后在车尾按 Tab。车内有 18 格。物品可拖入、换位或双击取回。行驶中开背包会暂停，预览不写个人存档。

去一号仓长桌左侧找绿十字木箱。F 开盖或拾取，G 合盖、搬起、放下或在开启的尾门装卸。沿路东行过 11 号站，到船厂食堂卸货。开 F6 巡逻后，打破木箱会惊动附近感染者。

在带素材的独立审核目录中，使用空配置运行 Godot 4.8，参数为 `--headless -s verify_car_storage.gd -- --quay`。另两套专项使用 verify_freight.gd 和 verify_freight_hits.gd。

## P3Z · 一号仓卷门

沿用 **Quay_Preview.cmd**。停稳按 F 下车，步行按两次 F4 到仓前。对准门柱黄色开关按 F，三扇卷门可独立升降。仓前按 F6 开关试用巡逻，F1 切季节。冬天关门能减轻降温。旧档默认全开。

使用空的独立配置，在带素材的审核目录运行 Godot 4.8，参数为 `--headless -s verify_shutters.gd -- --quay`。

## P3Y · 港湾东街

在有审核素材的目录启动 **Quay_Preview.cmd**。开局坐在已检修的白色旅行车内，先直行约 140 米，再减速右转进一号仓。右门通后场，左门通维修间。按空格刹车，F 下车，H 或 V 切视角。Tab 打开背包后选任务。步行时按 F4 切换街区、南坡、医院、11 号站和食堂。试玩使用隔离配置，正常生存仍需检修和加油。

本次新增 24 栋 URBAN 公寓外景、13 辆停放车辆和一条可往返的山径。复测使用 Godot 4.8，在隔离配置下运行 `--headless -s verify_quay.gd -- --quay`。

## P3X · 船厂工人食堂

在带素材的审核目录运行 `Dock_Preview.cmd`。沿 11 号站北侧路肩向东走约 270 米，过油罐进食堂补给，再到南岸船厂。F 开门、取物和落座，Tab 查看任务，F6 试巡逻。[操作、实机图与复测](../../docs/北岸P3X船厂工人食堂.md)。

## P3W · 雪松镇 06 号楼

在带素材的审核目录运行 `Home06_Preview.cmd`。从诊所往东沿路走约 120 米，找路北的 06 号楼。F 开门、取物，Tab 查看任务和穿戴，过马路去公交亭坐下。F6 开关巡逻。[操作、实机图与复测](../../docs/北岸P3W雪松镇六号楼.md)。

## P3V · 雪松镇冬季补给

在带素材的审核目录运行 `Cedar_Preview.cmd`。8 号站红棚取木材、长枝和翻盖打火机，双击长枝后向东走约 500 米。诊所内左侧取药，右侧靠近火炉按 Tab 生火。F 坐下或起身，F6 试巡逻。参见[操作、实机图与复测](../../docs/北岸P3V雪松镇冬季补给.md)。

## P3U · 滨海市医院急诊

在带素材的审核目录运行 `Ward_Preview.cmd`。Tab 选「任务」，F4 从医院去 11 号站，F 取箱、装入旅行车后备箱或交付，F6 在医院试巡逻。向西回到急诊后在左侧 11 号台交付。[操作、实机图与复测](../../docs/北岸P3U滨海市急诊与补给.md)。

## P3T · 南港海关车辆检修

在带素材的审核目录启动 `Motor_Preview.cmd`。按 Tab 看任务，用 F 开机盖、装件、加油和入座。左前门进驾驶位，WASD 开车，空格制动，H 或 V 切视角，L 开灯，停车后 F 下车。巡览使用独立临时目录。[操作、实机图与验收记录](../../docs/北岸P3T车辆检修与驾驶.md)。

## P3S · 警局、消防站与港湾路 18 号

在带素材的审核目录运行 `Port_Preview.cmd`。从警察局起步，Tab 选「任务」，F 取物或操作门，F4 切换巡览点，F6 在主街开启巡逻。消防车库卷帘门升起后用墙边开关。18 号首层的厨房可开吊柜和洗衣机。双击背包右下角短枝提示在平地搭火。[试玩说明、实机图与回归结果](../../docs/北岸P3S港区公共服务与住宅.md)。

## P3R · 滨海市港区

在带素材的审核目录运行 `Port_Preview.cmd`。F 开门和拾取，M 打开地图，F4 在诊所、食品店、南港海关与南岸船厂间切换。靠近店铺按 F6 开关巡逻。巡览隔离存档，普通生存沿用区域加载。[实机路线、URBAN 转换和测试](../../docs/北岸P3R滨海市港区.md)。

## P3Q · 海岸、公路与检修院

[巡览说明和测试记录](../../docs/北岸P3Q海岸公路与检修院.md)。在带素材的本地审核目录运行 `Coast_Preview.cmd`。F4 换地点，F1 至 F3 切换季节、天气与时段。按 M 查看地图，街区内再按 R，End 找最近油站。带参数 `--service` 可走检修院任务。两条巡览均隔离存档。历史导出包仍为 P3O。

## P3O · 北线供暖站与街区生存

[试玩与存档说明](../../docs/北岸P3O街区生存.md)。在带素材的审核副本运行 Combat_Preview.cmd。供暖站巡览使用 `-- --seasons --plant`，战斗用 `-- --range --outbreak --arsenal`。同步代码时包括 portraits 和 sfx 两个子目录。主回归使用 `--headless -- --check`，指定独立 APPDATA 和 LOCALAPPDATA。

## P3N · 双角色塑形

在带素材的审核工程双击 [Character_Preview.cmd](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/Character_Preview.cmd) 试穿。A / D 切换初始男女，滚轮切近景，拖动人物旋转。Ctrl+Z 撤销，Enter 确认，Tab 查看背包，F8 在试穿中演练重生。[换装、存档及屏幕对比检查](../../docs/北岸P3N双角色塑形.md)

## P3M · 雾灯与夜归

在带素材的审核工程双击 `Night_Return.cmd`。F 合闸，后退过街，向东绕开感染者。到三道箭头处右转，沿灯回站前街。M 看图，F7 重试，F4 转为自由巡览。正常生存和练习共用电箱、光照和追踪规则。仅练习显示分段提示及计时。[路线、测试和已知问题](../../docs/北岸P3M雾灯与夜归.md)

## P3L · 林务暖屋与雪迹

在带素材的工程双击 `Season_Preview.cmd`，从初始画面按五次 F4 到暖屋。北墙工作台有打火机、木材、树皮、长木棍。走雪地后回头看鞋印。Ctrl 慢行能缩短冰面刹停距离。[地图、实景与回归](../../docs/北岸P3L林间暖屋与雪迹.md)

## P3K · 四季与裁缝室

带素材工程双击 `Season_Preview.cmd` 进入独立巡览。F1 季节，F2 天气，F3 时段，F4 地点。普通模式继续用原入口。Tab 查看天气和保暖情况。北线 14 号楼二层东户有加绒长裤、剪刀和炉子。[试玩与技术交接](../../docs/北岸P3K四季与裁缝室.md)

## P3J · 北线住宅区

普通生存模式从商店右侧穿过 ДОМ 14 路牌，沿公路经过候车亭和输电塔，到路障前左转。穿过供暖管桥可到 14 号楼。首层可搜刮，院内可打水。拿到纸图后用 M 打开、End 切换线路。[路线、实景与存档验证](../../docs/北岸P3J北线居民楼.md)

## P3I · 货场与西路

普通生存模式沿南线过水塔，进蓝色集装箱旁的 04 号库房。F 开铁柜会引来附近的疾行者，办公桌可取开罐器。货运站广场向西能接上带反光标杆的返程便道。[路线与验证](../../docs/北岸P3I货场与西路.md)

## P3H · 南线货运站

正常游戏从公交站东侧向南走 156 米，经过检查岗、水塔和货场，到候车厅按 F 开门。拿到纸图后按 M 查看南线，方向键预览五个地标，Home 跟随人物，PgUp / PgDn 切换区域图。西侧车辙通回站前街。[本轮路线、实景与回归](../../docs/北岸P3H南线货运站.md)

## P3G · 街区遭遇

[战斗练习](E:/codex/AbyssFarm3D/builds/TISHINA_P3G_Encounter/街区遭遇.cmd) 使用 `-- --range --outbreak`。F6 轮换五种遭遇，F7 重试。[角色试穿](E:/codex/AbyssFarm3D/builds/TISHINA_P3G_Encounter/角色试穿.cmd) 使用 `-- --fitting`。两者均隔离正常存档。见[角色修复和战斗测试](../../docs/北岸P3G街区遭遇.md)。

## P3F · 楼梯与负重

[新版试玩](E:/codex/AbyssFarm3D/builds/TISHINA_P3F_Field/楼梯与负重.cmd) 在 12 号店的外楼梯前开始。上楼按 F 进入值班室，Tab 查负重。试贴墙机瞄、后退复瞄和双手挥斧。此入口使用 `-- --range --patrol`，跳过正式存档。正常游玩启动 TISHINA.exe。见[完整说明与测试记录](../../docs/北岸P3F楼梯与负重.md)。

## P3E · 动作与纸图

参见[验证记录与限制](../../docs/北岸P3E动作与纸图.md)。在带 art 的独立目录使用 Godot 4.8。隔离用户目录后运行 `--headless -- --check`、`--headless --script res://verify_north_paper.gd` 和 `--headless --script res://verify_stove_saves.gd`。预建 proof 目录后用 `-- --stride` 和 `-- --motion` 对照实机。正式包也要检查完整日志，不能只看退出码和 RESULT。

## P3D · 试枪与试穿

[变更和复测](../../docs/北岸P3D逐项记录.md)。在带 art 的独立工程目录、隔离用户目录下运行。Godot 4.8 的 `--headless -- --check` 含 484 项。用 `-- --motion` 在图形模式下采样换弹、双手、投影和动门弹孔，预先创建可写的 proof 目录。新增 `-- --fitting`，保留 `-- --range` 与 `-- --dusk`。弹孔需要支持 Decal 的渲染方式，检查脚本不能替代实机画面检查。

## P3C · 第一夜

[试玩入口与验证记录](../../docs/北岸P3C逐项记录.md)。在含 art 的独立工程目录操作。常规启动沿用 P3A / B 存档，`-- --dusk` 为黄昏试用，`-- --range` 为枪械试用，均跳过正式存档。`-- --winter` 截取十张实机图，须在可写开发目录中备好 proof。内部测试另设 APPDATA 和 LOCALAPPDATA，`--headless -- --check` 运行 426 项。

新帽子和图标用 Blender 后台执行 `pipeline/bake_watchcap.py -- <art目录>` 生成，侦察员头像由独立副本的 `-- --cast --bake` 生成。打包入口 `--headless --script res://package_demo.gd -- <输出PCK> <轻量副本目录>`。后一个目录使用仓库 tools 下的 compact_medical_glbs.gd 和 repair_cow_hooves.gd 生成，参数依次为源 art 和输出目录。文件名保留，原件不动。

**P3B Windows Demo**　[快速测试](E:/codex/AbyssFarm3D/builds/TISHINA_P3B/快速测试.cmd) · [正常启动](E:/codex/AbyssFarm3D/builds/TISHINA_P3B/TISHINA.exe) · [完整 ZIP](E:/codex/AbyssFarm3D/builds/TISHINA_P3B.zip)

废车旁的快速测试入口使用 `--range`，不读写正式存档。1、2、3 分别选择 M4、Romero、消防斧。正常入口沿用 P3A 存档。打包版与独立解压版各通过 362 项检查，旧炉火专项另通过 23 项，等待玩家复测。

**2026-12-17**　[启动 P3A Windows Demo](E:/codex/AbyssFarm3D/builds/TISHINA_P3A/TISHINA.exe) · [P3 完整工程](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/) · [键位](E:/codex/AbyssFarm3D/docs/键位表.md) · [问题清单](E:/codex/AbyssFarm3D/docs/北岸试玩问题清单.md) · [交接](E:/codex/AbyssFarm3D/docs/北岸开发计划与AI交接.md)

P3A 已交付，街区通过 [318 项脚本检查](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/proof/cast2-street.log)。首次在“幸存者”中选人，含 2 名原角色和 36 名新增角色。用 A / D 切换，拖动旋转，滚轮缩放。调整外观后按 Enter 进入街区，本次选择随存档锁定。死亡后角色、性别和服装重新随机生成。P3A 的枪械动作只在选人页预览，街上不能开枪，攀爬废车用 V。

## P3B 试玩版试玩路线

1. 出生后向前走到门牌 12，面对门按 F。进店左转，在地上找 M4、Romero 和斧头。对准物品按 F 拾取。Tab 打开背包，把要试的物品拖到手持区或绑定到快捷位，关背包后按 1–5 或滚轮选择。
2. 走到街上，左键点射，按住右键机瞄。短按 R 让 M4 换弹匣或给空仓的 Romero 装一发，长按 R 卸弹。装填中按 Esc 取消，查看右下角余弹。持枪时 F 优先开门或拾取，面向空处按 F 检视。
3. H 或鼠标中键切换第一、第三人称。站立持斧，左键挥砍，按住右键格挡。检查两只手是否贴着斧柄。街区有兔子可测命中，格挡暂时只能检查姿势。
4. 出店找废车。站立靠近并正对车身，按空格自动判断。高度合适、上方通畅且有落点时攀爬，太远或太高时跳跃。按 S 或 Esc 中断攀爬。P3B 已取消 V。
5. 回店从桌上拿罐头和空瓶，开后墙的木柜取开罐器。手持罐头长按左键开罐，再长按一次进食。带空容器到门外的压水井按 F 取水，双击满瓶饮水。捡到纸图后按 M 查看。
6. 去灌木旁按 F 取长枝，在背包双击折成短枝。靠近炉子，打开背包点“放入短枝”，再加木材或树皮。备好打火机或自制火源，按提示点燃。G 用于丢弃手持物。

## 存档与隔离测试

直接运行 Demo 时，用户目录是 `%APPDATA%\TISHINA_Street_Playtest`。启动会尝试读取自动档 `tishina_auto.json`，F5 / F9 对应手动档 `street_01.json`。死亡更新自动档，上一名角色的手动档不能撤销死亡。测试请用单独目录，避免覆盖试玩进度。

本仓库的 `tools/north_lab` 带 `.gdignore`，v0.8 主场景不会加载它。用本机带 `art` 的独立工程复测。在单独的 PowerShell 窗口运行下列命令，先切换到工程目录，再用 Godot 4.8 控制台版分别跑街区和炉火专项。

```powershell
Set-Location -LiteralPath 'E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab'
$godot = 'E:/codex/AbyssFarm3D/.tools/Godot_v4.8-stable_win64_console.exe'
$testDir = New-Item -ItemType Directory -Path 'E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/profile' -Name ([guid]::NewGuid().ToString('N'))
$env:APPDATA = $testDir.FullName
$env:LOCALAPPDATA = $testDir.FullName
& $godot --headless -- --check
& $godot --headless --script 'res://verify_stove_saves.gd'
```

分别核对两次输出的 `RESULT`。街区检查使用 `automated.json` 与 `automated_auto.json`。在同一隔离窗口运行 `& $godot` 可进入选人和街区，运行 `& $godot -- --bag` 可预览预装背包，手动档为 `backpack.json`。炉火专项已通过 23 项，覆盖 108 项版三字段到 183 项版四字段的兼容读取，详见[专项记录](E:/codex/AbyssFarm3D/docs/北岸开发日志-P3炉火存档.md)。脚本结果与真人试玩分别记录。

## P3B 构建与资源

在上面的独立工程目录，先用 Godot 4.8 控制台执行 `--headless --script res://package_demo.gd -- E:/目标目录/TISHINA.pck`。请使用新建的空目录，把同版 windows_release_x86_64.exe 复制为 TISHINA.exe。随包保留许可和试玩说明。快速入口执行 `TISHINA.exe -- --range`。在隔离目录执行 `TISHINA.exe --headless --log-file 日志绝对路径 -- --check` 并核对 [362 项检查](handoff/verify-P3B.txt)。使用 `-- --rifle` 可在含 proof 子目录的开发工程重拍两种枪械和斧头的动作。

pipeline 留存了本轮 Blender 5.3 后台处理脚本。素材、声音、肖像、缩略图及用户存档不随代码提交。原始工作目录为 E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/cast。按 cast.json 的顺序使用编号 0–17 的已整理素材，保留同级 ../tools/north_lab/art。bake_cast.py 需要在 -- 后传入 art 的绝对路径及可选编号，使用已有 ilya.glb。weapons.py 输出武器文件，随后用 local_time.py 将 M4 的输入 GLB 时间轴从每段零点起算，输出到新文件，核对后再用于游戏。不要在唯一可玩副本上运行重建脚本。原包授权仍需在公开分发之前核对。

## 历史审核包与截图

[历史源码包 · 183 项](handoff/NorthLab-183.zip) · [历史还原包 · 108 项](handoff/NorthLab-108.zip) · [原始退出警告](handoff/verify-108.txt)

两包均不含 art。下方为旧 NorthLab 的本地截图及当时键位，仅用于复核旧版。请勿用历史包覆盖 P3 工程。

[从街上开始](../../../AbyssFarm3D_AssetReview/NorthLab/启动审核.cmd) · [直接看背包](../../../AbyssFarm3D_AssetReview/NorthLab/预览背包.cmd) · [素材清单与待办](素材与问题.md)

| 画面 | 可以检查的内容 |
| --- | --- |
| [站前街](../../../AbyssFarm3D_AssetReview/NorthLab/proof/street.jpg) · [转向](../../../AbyssFarm3D_AssetReview/NorthLab/proof/turn.jpg) · [进店](../../../AbyssFarm3D_AssetReview/NorthLab/proof/loot.jpg) | 左上角留空。左下角箭头朝前，N 指向北，商店、水井和车站用不同图标标出。进入商店拉近地图。生命、体力、水分和饱腹依次以心形、闪电、水滴和苹果显示。 |
| [物品](../../../AbyssFarm3D_AssetReview/NorthLab/proof/bag.jpg) · [任务](../../../AbyssFarm3D_AssetReview/NorthLab/proof/tasks.jpg) | Tab 切换。左侧切换附近和任务，中间拖动人物旋转，下方可放入手持物。右侧有十个穿戴位和三组可折叠容量。左下角展开四项数值。 |
| [暂停](../../../AbyssFarm3D_AssetReview/NorthLab/proof/pause.jpg) · [近看人物](../../../AbyssFarm3D_AssetReview/NorthLab/proof/face.jpg) | Esc 暂停，F5 保存，F9 读取。O 近看，H 切换人物，J 发型，T 换装，6/7/8 改下颌、眉眼和鼻形。取得剪刀后用 K 修剪。 |
| [开罐](../../../AbyssFarm3D_AssetReview/NorthLab/proof/opener.jpg) · [取水](../../../AbyssFarm3D_AssetReview/NorthLab/proof/well.jpg) · [饮水](../../../AbyssFarm3D_AssetReview/NorthLab/proof/drink.jpg) · [营火](../../../AbyssFarm3D_AssetReview/NorthLab/proof/fire.jpg) | 审核动作、道具位置和光照。V 切换视角，N 切换昼夜，P 切换场景滤镜。 |

[旧版 183 项测试](handoff/verify-183.txt)全部通过。[显卡运行记录](../../../AbyssFarm3D_AssetReview/NorthLab/proof/shots.log) 对应 22 张实机截图，含不同视角和交互阶段。脚本选取机位，真人手感和其他分辨率当时尚未验收。

## 旧 NorthLab 素材重建记录

旧审核工程位于 E:/codex/AbyssFarm3D_AssetReview/NorthLab。重建时在独立目录恢复同版脚本及 project.godot，保留同级的 BlenderPSX/tiles、F:/Chrome下载 下的原包和原始文件。新建 art、source、proof 并各放一个 .gdignore。请在独立副本中重建，保留已有 Blender 工程的手工修改。

在审核目录中运行 font.ps1 可从本地已校验的 source/fusion-pixel-12.zip 还原字库及许可。仅在缺少压缩包时从发布页下载。随后用 Blender 5.3.1 后台运行以下命令，最后在此目录运行 Godot 4.8 生成缩略图。程序可执行文件应使用本机路径。

```powershell
& $blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P bakery.py -- world kit actor
& $blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P street.py -P stump.py -P psx.py -P winter.py
& $godot --audio-driver Dummy --quit-after 480 -- --shots
```

界面使用 rohhsa 的 FREEPSXUI (1) 中 Skin05 的选区。背包采用玩家给出的布局，街道小地图和状态图标由 radar.gd 绘制。字体使用 TakWolf 的[缝合像素字体 12px 简体中文等宽版](https://github.com/TakWolf/fusion-pixel-font/releases/tag/2026.11.10)，正文 12 像素，重点文字 24 像素。授权文件见 art/OFL.txt 和 art/LICENSES。字库按项目加载，不改系统字体。
