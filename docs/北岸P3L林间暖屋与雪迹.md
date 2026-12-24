# 北岸 P3L · 林务暖屋与雪迹

2026 年 12 月 24 日 · Godot 4.8 Forward+ · 以 P3K 的 cf66588 为基线

## 从暖屋过一夜

[四季巡览](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/Season_Preview.cmd)从 14 号楼开始，连续按五次 F4 到林务暖屋。F1 换季、F2 换天气、F3 换时段。巡览预带厚衣、皮靴和少量燃料，不读写生存存档。[正常生存](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/启动审核.cmd)可按 F5 保存、F9 恢复。

1. 从 12 号商店向北走，依次经过候车亭和输电塔。路牌「ОБОГРЕВ」指向公路东侧。约 187 米处右转，走过雪地，从常开的西门进屋。拿到街区地图后按 M 可以查西门直线距离。主路前往 14 号楼的 420 米里程保持不变。
2. 先在门廊停留，按 Tab 看遮蔽和体温。门廊挡雨雪，进屋才算室内。薄衣、湿鞋和冷炉的组合仍会失温。
3. 面对北墙工作台，按 F 依次拾取木材、树皮、长木棍和塑料打火机。树皮计入材料数。Tab 双击长木棍获得两根短枝。靠近东墙火炉放入短枝、加木材、点燃。不携带其他燃料也能从零生火。单次短枝加木材能燃烧 200 秒。可以用树皮加 35 秒。鞋子靠火烘干。
4. 路边灌木按 F 取枝，南侧树桩拿斧头取木材，拿小刀取树皮。新灌木、木材分别按 80、70 秒恢复。工作台物品用完不会因为读档凭空补回。熄火后观察烟囱停烟和屋内余温衰减。
5. 走出门廊，按住 Ctrl 慢行再松手，比较皮靴与运动鞋在冰面上的滑行。回头看雪印。附近感染者的脚印更宽，腿伤后步距更短，一侧有拖痕。

[降雪时的暖屋](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3l/proof/f_hut.jpg) · [夜间门廊](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3l/proof/f_night.jpg) · [工作台与炉子](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3l/proof/f_hearth.jpg) · [雪地足迹](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3l/proof/f_steps.jpg) · [纸图](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3l/proof/f_map.jpg)

截图为本机渲染。拍摄时预设了时段、天气与点燃的炉子，四件拾取物保留在桌面便于对照。生存流程另用脚本从冷炉、空材料开始测试。

## 验证记录

| 项目 | 通过 | 覆盖 |
| --- | ---: | --- |
| [带素材主回归](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3l/proof/shared-final.log) | 1110 | 含 46 项新路线专项、分层地图、战斗、装备、脚印、拾取、供暖与存读档 |
| [巡览与气候](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3l/proof/verify_climate.log) | 27 | 六站轮转，28 日共 40,320 个游戏分钟，雨雪、雾、冻融、晴阴与跨年 |
| [原版纸图](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3l/proof/verify_north_paper.log) | 205 | 旧纸图独立回归 |
| [炉火兼容](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3l/proof/verify_stove_saves.log) | 23 | 原 108 与 183 版炉火迁移、异常值拒绝 |
| [P3J](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3l/proof/legacyJ.log)、[P3K 早期](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3l/proof/legacyK.log)、[P3K 正式](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3l/proof/finalK.log) | 各 6 | 独立副本，分别为 122、126、127 件物品，读取后比对文件，再明确保存到新版并读回 |

全冰、平路、轻负重下，按 60 Hz 物理步实测。松开前进键后，运动鞋常速滑行约 0.789 米，皮靴常速约 0.548 米，皮靴配合 Ctrl 慢行约 0.090 米。实际距离随结冰程度、初速度、装备、负重变化。冰面控制当前用于步行。车辆仍为场景内可攀爬的废车。

## 缺陷和处理

- 原先硬质铺路遮住地表足迹。将铺装收回到门槛两块板，门前留出落雪区。将台阶音效的短暂保持状态与地形反馈分开，避免路肩落差吞掉厚雪提示。
- 树桩美术包围盒连低矮树根一起计算，砍下的木材可能落在碰撞体里。现用树干单独阻挡，原木朝玩家一侧掉落，实测可直接拾取。
- 早期 P3K 有 10 台炉和二楼门，但只有 126 件物品。只在该布局的裤子、湿度、地面记录均缺失时补齐。旧存档落点与新屋重叠时移动到门廊，旧物资与营火移至户外。旧采集计时器补齐新位置，原有顺序和剩余时间保留。
- 采用 16 米方形局部贴图，地表着色器叠加足底压痕与积雪边缘。最多保留 64 枚，平静天气约 96 秒，降雪约 24 秒，化雪或读档清空。是近距离视觉线索，尚未加入敌人嗅探或循迹逻辑。
- 暖屋按开放遮风廊设计。手动开关门、可穿戴反光背心、全地图永久足迹均未做。新位置还需真人判断浓雾辨向、火光可见性和夜间危险程度。

## 接力

工作区 `tools/north_lab`。新脚本为 `road_hut.gd`、`snow_trail.gd`、`trail_checks.gd`。地图沿用稳定 ID，暖屋为 6，路线顺序 0、1、2、6、3、4、5。保存沿用版本 4，暖屋炉火与余温追加到索引 10。按现有要求只提交本地 Git，未更新历史发行包。测试隔离目录为 `E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3l`，`backup` 保留改动前脚本。验证使用隔离的 APPDATA 和 LOCALAPPDATA，进入工作目录后执行 Godot，不使用 --path。

下一步建议在阴天傍晚沿「供暖站 → 林务暖屋 → 商店」实走回程，测厚衣负重、能见距离与感染者追击的组合，再确定路边避难点和服装扩展优先级。
