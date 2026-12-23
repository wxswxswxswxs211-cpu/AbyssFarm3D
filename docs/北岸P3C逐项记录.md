# 站前街第一夜 · P3C

2026-12-23　[需求原表](E:/codex/TISHINA_P3B_需求核对清单.md) · [第一夜入口](E:/codex/AbyssFarm3D/builds/TISHINA_P3C/黄昏试生存.cmd) · [Windows ZIP](E:/codex/AbyssFarm3D/builds/TISHINA_P3C.zip)

## 从一场雨开始试玩

17:26 出生在 12 号店外，天气将在实际游玩 48 秒后转雨。F 开门，进店向右，炉前打开 Tab，点「放入短枝」「加木材」「点燃 / 熄灭」。收起背包，靠火观察回温。出门淋雨再进屋，分别试干外套、湿衣物、只躲雨、靠炉火。两个试用入口都不会续读、手动保存或自动覆盖正常进度。

| 编号 | 已交付的内容 | 仍需验证或扩展 |
| --- | --- | --- |
| 001 | 昼夜时刻与饥饿、口渴、受伤、失温计时入档。雨夜可找干衣、拿工具、进屋点火复温 | 长期物资平衡和更大世界仍未验收 |
| 002 | 阴云、叠山、两侧输电线、木屋门窗与信箱、公交站牌、店内冷暖分区 | 本版范围是站前街，雷达站、苏式大楼和工业走廊未扩建 |
| 003 | 天黑后衣物种类与淋湿程度共同影响体温。室内外风声过渡、原有环境音乐随时段调整，增加近火燃烧声 | 长时间游玩节奏及音量需听感复测 |
| 004 | 保留像素材质和低面轮廓，压低冬季植被的亮绿与橙红，修复松树大黑板、人物四肢冬装纹理和侦察员白模 | 仍有外部角色法线、比例和服装差异 |
| 005 | 太阳方向、明暗和色温随时间变化，暮色路灯渐亮，雨天降低直射光，火光投影。近处 7.5 米不加距离雾，关闭额外噪点 | 路灯阴影集中在主街中段。远电线动态闪烁待复测 |
| 006 | Blender 扫描 178 件源模型，177 件导入。新增 412 面针织翻边帽。识别奶牛四蹄无 UV，副本使用原材质底色 | [审计结果](北岸P3C模型检查.md)记录源资产问题，独立检查不能代替逐件美术验收 |
| 007 | 换帽、头发收纳、保暖、图标和模型一起生效。首轮逐人检查帽子挂点与摘下恢复 | 其余车辆和武器的功能拆件留到对应清单 |
| 008 | 包内排除空树、旧针织帽与未用药片模型，两件医疗道具仅换轻量贴图。保留原文件 | 检查近景的标签清晰度 |
| 009 | 使用本地授权素材与 Blender 自制帽子，没有新增外部下载 | 正式分发前复核第三方授权 |
| 010 | 检查两把枪与斧头第一人称、帽子、背包、木屋、商店、点火等画面。修正 Romero 检视及换弹袖口穿镜 | 梅丽尔与鬼面的手部权重、部分手指接触和极端捏脸仍需检查 |

## 本轮采用的试玩参数

现实 24 分钟走完一昼夜。普通新档 14:00 起步，旧档按原昼夜标志恢复为 14:00 或 22:00。N 保留为快速切换，背包、选人、暂停、地图不推进游戏时钟。穿干的绿外套、皮靴、手套和帽子可以抵消夜间寒冷。湿鞋仍需烤火。参数有待玩家反馈。

## 验证记录

- [开发目录](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/proof/p3c_final.log)、[打包版](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/proof/p3c_packtest.log)与[独立解压版](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/proof/P3C-zip.log)分别通过同一组 426 项。[旧炉火](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/proof/P3C-stove.log)专项 23 项通过。
- 15 个解压文件逐一核对一致。[压缩包校验记录](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/proof/verify-P3C.txt)。解压后的正常、枪械、黄昏入口在独立存档下分别启动 110 帧，退出码均为 0。
- [街区夜景](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/proof/p3c_night.jpg) · [黄昏](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/proof/p3c_evening.jpg) · [炉前背包](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/proof/p3c_help.jpg) · [店内](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/proof/p3c_inside.jpg)。截图和脚本通过均不等于玩家已验收。
