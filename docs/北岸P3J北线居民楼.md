# 北岸 P3J · 从站前街到 14 号居民楼

2026-12-24 · 本地开发版 · Godot 4.8 Forward+

区域图规划的 19 处地点里，现可从站前街走到北线 14 号居民楼和南线 15 号货运站。北线从路口量到楼前斑马线为 420 米，过斑马线再走约 6 米到门口。两条路线共用原有的生存世界、物品和存档。

[带素材的本地工程](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/project.godot) · [日夜四景](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3j/proof/avenue.jpg) · [沿线十八景](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3j/proof/northern.jpg) · [住宅详图](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3j/proof/flat_map.jpg) · [区域总图](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3j/proof/region_map.jpg)

## 不开地图怎么走

| 从站前街累计 | 看哪里 | 能做什么 |
| --- | --- | --- |
| 0 米 | 面对 12 号商店，右手边有 ДОМ 14 横牌 | 从井和树之间的小路往北走。返程认 МАГАЗИН 商店标牌。 |
| 80 米 | 右边有松林和落日马赛克的候车亭 | 到棚下避雨，拿长椅上的急救包，使用可恢复 35 生命。 |
| 160 米 | 输电塔和横跨道路的电线 | 继续向北，前方路障是转弯提示。 |
| 232 米 | 路障前的蓝色左箭头 | 向西走 188 米。夜间路灯间有未照明的路段。 |
| 335 米 | 红白烟囱、锅炉房和架空供暖管 | 从标有 4.5 米净高的管桥下穿过，远处楼侧写着 14。 |
| 420 米 | 斑马线、绿色楼门和秋千 | 右手边进楼，过街到秋千旁的压水井。 |

拿到商店内的纸图后，M 打开。End 在北线住宅区和南线铁路之间切换，方向键预览地标，Home 回到当前位置，PgUp 或 PgDn 切换区域图。查看地图不移动角色。小地图会标出楼门和水井。

## 进屋后的一条搜刮路线

1. 对准绿色木门按 F。门向内开。门扇遇到玩家会暂停，往后退一步让出空间才会继续转。门厅有信箱和封闭的电梯，搬家箱旁的帆布背包装备后提供 18 格。
2. 从门厅左转，在厨房台面拿罐头，餐桌拿空饮料瓶。后方洗衣房可进入。穿过门厅去客厅，在茶几找到开罐器，能打开刚捡到的罐头。
3. 进入卧室，床边是皮靴，柜面上有一件上衣。靴子磨损和衣物湿度分别记录。上衣也可作为裁剪材料。候车亭一件和楼内六件都有独立的持有、落地、使用或穿戴状态。
4. 出门过街，拿着空瓶靠近 ВОДА 牌下的压水井，按 F 蹲下接水。Esc 能在装满前中断，水流会停，瓶子仍空。喝完保留瓶子，可再次取水。操作这里的泵不会带动商店旁的泵。

## 本轮排错

| 现象 | 原因和验证方法 |
| --- | --- |
| 北上不远就被拦下，远景山体盖住新路 | 原世界边界穿过新路。重新计算街区外边线并后移远景。用角色碰撞体连续往返 840 米，检查四处外边界。 |
| 道路可走但后续的灯和废车不见了 | 旧检查只验证通行。新路灯给 OmniLight3D 写入了不适用的显示距离属性，导致后续布置中断。改用灯光距离淡出，并检查白天熄灯、夜间亮灯和六辆车生成。 |
| 转弯处电杆占道，回程路牌妨碍取水 | 把两者移到路肩。检查路牌视线、门口到院内压水井的步行路径和管桥净高。 |
| 从楼内开门时玩家挡在门后 | 保留门扇的避让碰撞。自动测试先验证门会停，再退开、等待门开足并走到楼外。 |
| 部分破窗看得见外面 | 四扇窗各留一个可穿过的缺口。射线能穿过缺口，旁边完整玻璃和实墙挡住射线。玻璃暂时不能打碎。 |

## 验证记录

- [带素材工程完整回归](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3j/proof/shared-final.log) 与 [隔离工程](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3j/proof/full4.log) 分别通过相同的 904 项，比 P3I 增加 81 项。另跑 [区域纸图 205 项](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3j/proof/verify_north_paper.log) 和 [旧炉火 23 项](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3j/proof/verify_stove_saves.log)，均无失败。
- [P3I 旧档与正常物理循环 7 项](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3j/proof/legacy.log) 通过。隔离副本读取时保留旧物品、旧伤势和原文件，从 115 条补到 122 条物品记录。按 F 开门、捡瓶、打水后，用 F5 保存和 F9 恢复验证门、水和人物位置。另测破损的门角度、靴子耐久或湿度记录，确认拒读时不会部分修改当前人物。
- [图形渲染记录](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3j/proof/preview.log) 来自本机 Forward+。自动测试和人工查看截帧独立于真人试玩。仓库、隔离版和本地素材版的 20 份脚本内容一致。本批没有打包、发布或改写历史试玩包。
- [中途运行日志](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3j/proof/shared-source.log) 记录了测试退出时 12 个 ObjectDB 实例未释放。两次详细复跑和末轮两套 904 项未复现，原因尚未定位。[详细日志](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3j/proof/shared-verbose1.log) 另有 glTF 顶点数据未声明步长、引擎按紧密排列读取的警告。保留日志，未认定已修复。

## 交接和下一批建议

外景由 north_road.gd 和 north_works.gd 构建。楼体和物资分别在 housing_block.gd 与 housing_goods.gd。路线坐标集中在 housing_chart.gd，纸图、雷达和世界共用。运行普通生存模式看场景，回归入口为 checks.gd 中的 housing_checks.gd。运行测试要用隔离的用户目录。

本批只开放首层。上层、锅炉房和车库仍是外景。北线尚未新增专属敌人。下一批优先给住宅区加可以避开的感染者巡逻，测试噪声、门窗遮挡和水井取水风险，保留一条安静的离开路线，再扩展楼梯间。
