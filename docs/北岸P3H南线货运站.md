# 北岸 P3H · 从站前街到货运站

2026-12-24 · Godot 4.8 · 本地开发版

本轮按《北岸重构任务书》和北岸纸图的区域坐标选址。区域图上 15 号货运站离站前街最近，相差 39 格，每格 4 米。主路从站前街路口延伸到站前广场，全长 156 米。其他 18 个区域地点仍在规划中。

## 怎么走

在带素材的 [北岸工程](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/project.godot) 启动正常游戏。先到 12 号商店取纸图，出门穿过站前街，找到公交站东侧两所民房之间的南向公路。沿 СТАНЦИЯ 路牌走，无需传送。没拿地图也能走完全程。

| 路程 | 实景与交互 |
| --- | --- |
| 0 米 | 站前街路口。按 M 看纸图，左边是路线，右边是周边细节。 |
| 40 米 | 从西侧路障缺口进检查岗，桌边能拾取绷带。 |
| 73 米 | 东侧的高水塔是定位地标。天暗后沿路灯、电线杆继续向南。 |
| 107 米 | 西侧集装箱货场有一罐食物。 |
| 156 米 | 到达站前广场。往东走到钟下，按 F 开候车厅北门。售票处有药，行李架附近有罐头。穿过南侧出口到站台。 |

返程可从广场西侧沿红色标杆与雪地车辙向北走，回到站前街。候车厅能遮雨，开关门会避让站在门扇路径上的玩家。铁轨可以步行横穿，三节棚车、两节罐车为静态场景，车厢内部暂未开放。铁轨以南设有边界。水塔暂不能取水，南线没有新增固定敌人。

## 地图和存档

- M 打开或收起纸图。方向键在五处地标间切换，Home 回到人物当前位置。预览地标只移动图面。PgUp / PgDn 切换区域图，Esc 收起。小地图跟随角色越过原街区边界。
- 站前街和新南线共享存档。F5 同步保存人物、门和拾取状态。F9 恢复。旧档缺少铁路数据时，北门默认关闭，四件新物资放在各自位置。单纯读取不会重写旧文件。正常保存和退出仍会更新自动档。
- 入口脚本为 `tools/north_lab/south_line.gd`。候车厅和铁轨分别在 `freight_hall.gd`、`freight_rail.gd`。地图细节在 `south_chart.gd`。区域图保留 `north_index.gd` 的原始网格，南线用实景米数定位。

## 验证

以下为本地脚本与显卡渲染检查，未做真人试玩验收。代码工程与带素材工程的 17 份改动脚本已逐一核对。

| 检查 | 结果 |
| --- | --- |
| 北岸全套 `--headless -- --check` | [755 项通过](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/map_p3h/proof/shared-source.log)，含分段实走主路、西路、货场、检查岗、双轨、候车厅进出、门防夹、遮雨、物资使用与坏档拒绝。 |
| 区域纸图与旧炉火专项 | [纸图 205 项通过](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/map_p3h/proof/verify_north_paper.txt)，[炉火 23 项通过](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/map_p3h/proof/verify_stove_saves.txt)。 |
| P3G 隔离档 | [旧档验证](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/map_p3h/proof/legacy.txt)保留原 107 项和街区遭遇状态，补齐到 111 项。手动保存和自动档仅外观记录时间相差约 2 毫秒。读档可返回站内。 |
| 实机画面 | [沿线实景](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/map_p3h/proof/route_views.jpg) · [方向与全程](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/map_p3h/proof/route_map.jpg) · [站区详图](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/map_p3h/proof/route_detail.jpg) |

## 问题与下一步

检查岗路障原先横在直达路线上，已留出缺口并同步图面。车站药品有独立编号，旧逻辑只识别原药瓶，现已接入治疗与消耗判定。楼梯踏步边缘站立时有缓慢滑移，已限定静止时的落脚修正并复跑原检查。

建议下一批先在黄昏、雨雪和不打开纸图的情况下验证返程辨识度，再补货场侧线搜刮和遭遇。沿用 2～4 项合并汇报，本批没有打包新 Demo。
