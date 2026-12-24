# 北岸 P3I · 货场库房与西侧便道

2026-12-24 · 本地开发版 · Godot 4.8 Forward+

这一批继续打磨 P3H 既有的 156 米南线，在货场增加一处可以进屋搜刮的库房。没有新增区域图编号。19 个规划地点中仍只接通 15 号货运站。

[实机交互四帧](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/yard_p3i/proof/patrol_preview.jpg) · [库房与返程实景](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/yard_p3i/proof/beta_views.jpg) · [货场纸图](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/yard_p3i/proof/beta_map.jpg)

## 试玩路线

用 [带素材的北岸工程](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/project.godot) 进入普通生存模式。历史试玩包和训练场保留原样。

1. 从 12 号商店前的路口沿公路向南。过检查岗和水塔后，约在全程 107 米处，向西找蓝色集装箱和写着 СКЛАД 04 的库房。绕到南侧，从托盘与墙之间走进装卸门。
2. 办公桌上有开罐器。北墙的铁柜关闭时，柜内物资不会在附近栏出现。对准铁柜按 F，等柜门完全滑开，可从两层搁板分别拿走急救包、旅行罐头和绷带。有物资剩余时，对准黄铜把手按 F 可关柜。角色向后走出触及范围，或者在伸手前按 Esc，都能取消开启。
3. 拉开柜门会发出金属声。货场东南的疾行者若仍在附近，会绕过集装箱和托盘，从南门进屋。安静地沿公路或西侧便道走，可以绕开它。冲刺或开枪有暴露风险。受伤和死亡可存档，读档会把存活的敌人放回巡守点。
4. 抵达货运站后从广场向西，看 МАГАЗИН 箭头和反光桩，沿车辙北返，在民房间穿过去后右转回商店。拿过纸图可按 M 看绿色返程路线。白天降雨，天色转暗后同一轮降水转为飘雪。库房和候车厅可遮蔽雨雪。

## 修复与验证

| 实际问题 | 原因及处理 |
| --- | --- |
| 柜内有急救包时，瞄准把手会误拿物品 | 旧版先匹配宽范围的拾取目标。现在比较把手和物品与准星的偏差，并单独验证第一、第三人称和隔墙情形。 |
| 从部分站位开柜后，疾行者在托盘外打转 | 感染者看得到玩家上身，却无法跨过托盘。现在先用身体碰撞体检查近路，再决定是否放弃绕行。固定回归覆盖四个柜前位置，另测 25 个站位均可接近并攻击。 |
| 雨雪粒子在运行，画面里却看不见 | 屏幕滤镜盖过了透明粒子。把雨雪排在滤镜之后绘制，保留场景深度遮挡，贴近镜头时淡出。显卡复看了雨雪中的返程画面，用室内外切换检查验证了屋顶遮蔽。 |
| 西侧连续返程检查在半路结束 | 最初给新测试的每段只留 20 秒。改用距离和步速确定步数上限，仍检查全程碰撞、到达位置和五处路标的视线。 |

### 测试凭据

- [完整回归](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/yard_p3i/proof/shared-source.log) 823 项通过。另跑 [区域纸图](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/yard_p3i/proof/verify_north_paper.txt) 205 项、[炉火存档](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/yard_p3i/proof/verify_stove_saves.txt) 23 项。
- [P3H 旧档](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/yard_p3i/proof/legacy.txt) 在隔离目录加载后，物品记录从 111 项补至 115 项，首次读取保留原文件。F5 / F9 能恢复柜门和伤腿状态。手动存档和自动存档的外观计时时刻分别记录。
- [实际物理循环](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/yard_p3i/proof/live.txt) 用 F 打开柜门、拾取急救包、原地等待，验证从应声接近到受击。[多站位测试](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/yard_p3i/proof/angles.txt) 另测不同站位下的绕障。

以上均为自动测试和渲染复核，未经过真人试玩。开发工程与本地素材工程核对 16 份脚本，未打包或发布。

## 交接

场景在 `depot_room.gd` 和 `return_trail.gd`，铁柜状态和迁移在 `depot_locker.gd`，敌人在 `encounter.gd` 和 `infected.gd`，回归入口在 `depot_checks.gd` 和 `yard_fight_checks.gd`。仓库大门停在敞开位置，只有内侧铁柜可以开关。铁柜声复用了工程现有金属接触采样。雨雪类型目前按天光判断，积雪深度固定。疾行者会调查开柜声，途中追击的具体位置仍不保存。

**下一批建议**　优先验证不用地图能否走完整个返程、取物后逃跑的时间是否合适。随后按区域纸图选定下一段可步行路线，给沿途设计至少一处用途不同的室内空间。
