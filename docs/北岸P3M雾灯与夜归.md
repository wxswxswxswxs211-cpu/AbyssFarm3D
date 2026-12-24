# 北岸 P3M · 雾灯与夜归

2026-12-25，Godot 4.8 Forward+。基于本地 P3L 的 98f014c 开发。这次看北线在冬夜能否走通、可见范围内有没有下一盏灯、被发现后有没有机会脱身。

## 从哪儿玩

[浓雾夜归](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/Night_Return.cmd)　[四季巡览](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/Season_Preview.cmd)　[正常生存](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/启动审核.cmd)

1. 夜归从冬季 22 时的 03 号配电箱开始。按 F 扳闸，红灯转绿。先按 S 向对面路肩退，再左转向东走。站在原地研究地图时，按 M 打开的纸图会暂停世界。
2. 路边的感染者先往扳闸处走。贴近它冲刺会不断暴露位置。过街后控制步速，重装时可按 Ctrl 慢行。见三道琥珀箭头右转向南，约 45 米处左边是林务暖屋。
3. 可以进屋生火取暖，也可以继续沿灯穿过商店后巷。抵达站前街显示用时。F7 清场重试，F4 离开夜归进入无追击的四季巡览。练习不读写手动档或自动档。
4. 正常生存从商店北行，232 米处向西。配电箱在管桥以东、公路南侧。没有地图也能按 F。开关和这名感染者的伤亡记入正常存档。合闸后只在夜间、晨昏或有雾时亮灯，平时处于待机。普通路灯独立供电。正常生存沿用原来的天气时长和自动保存规则。

[电箱近景](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m/proof/day_box.jpg) · [夜间开局](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m/proof/night_start.jpg) · [感染者接近](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m/proof/approach.jpg) · [路口](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m/proof/bend.jpg) · [右转后](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m/proof/south_start.jpg) · [纸图](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m/proof/paper.jpg) · [冬装预览](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m/proof/winter_bag.jpg)

## 本轮设计取舍

- 低位雾灯沿现有路桩设置，主动合闸后，纸图总览和局部箭头改指站前街，雷达标出开关。原先以最近一盏灯的距离验收，身后的灯会掩盖转弯后的空白。现在同时测量前方灯距，在南行入口和商店横牌旁补灯。
- 感染者的目视和听觉分开。追击曾共用记忆计时器，导致失去视野后仍然知道玩家位置。现在雾中搜索最后一次目击或听到的地点。按下冲刺键、空中移动和落脚是三种不同情形。卧姿、蹲姿、慢行、常速、冲刺的基础听觉半径分别为 1、1.75、2.7、5、9 米，重装最高乘 1.32，墙后乘 0.38。扳闸是一次独立的 AI 事件，没有加入新的录音。
- 默认男女角色现在能分别穿外套和加绒长裤，背包预览与实际人物一致。侦察员适配分块裤装，其他 35 个预设仍用原网格。没有改外部模型包。
- 练习只放一名供暖站感染者，起始雾天预留 360 秒。普通生存保留街道、庭院和货站敌人。练习计时不作为排行榜记录，F1 至 F3 仍能更换季节、天气和时段。

## 回归与已知问题

| 检查 | 结果 | 保留记录 |
| --- | ---: | --- |
| 主场景，包含受击打断、两种视角、负重、状态恢复及冲突档 | 1177 通过 | [本地可玩工程](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m/proof/shared-final.log) |
| 夜归路线、死亡、重试、返回、无存档 | 12 通过 | [整段输入模拟](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m/proof/verify_night_walk.log) |
| 七个巡览点、四季与 40,320 分钟的气候循环 | 29 通过 | [年历](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m/proof/verify_climate.log) |
| 区域纸图 | 205 通过 | [纸图](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m/proof/verify_north_paper.log) |
| 旧炉火存档 | 23 通过 | [炉火](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m/proof/verify_stove_saves.log) |
| P3L 真实旧档副本 | 5 通过 | [详细读取](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m/proof/replay-verbose-1.log) |
| 渲染版入口、合闸、引敌与切回巡览 | 4 通过 | [Forward+ 实景检查](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m/proof/p3m_render.log) |

合计 1455 项自动检查，重复运行只计一次。以 60 Hz 模拟移动，冰面系数 0.85，从电箱走到站前街约 118 秒，初始及到达生命值均为 80。另一次沿路中线每秒取样，测得下一盏引导灯最远约 13.94 米。数值仅代表脚本输入，没有把它当作真人体验或帧率测试。

- 新增电箱可能挡住旧档人物、物资或营火。旧档未含开关字段时只修正解析副本中重叠的位置。读档前后原始字节一致，验证后仅在隔离目录内试存。字段类型异常会拒绝载入。
- 已排除视角转开、接触前受击仍合闸、重生被记作到达等情况。新存档在工人出生点附近读入，改用备用位置，已覆盖两个落点之间的边界。
- 部分无窗口测试退出时有 [4 个 ObjectDB 实例警告](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m/proof/walk_exit_warning.log)。已在退出时断开播放资源并复测，详细模式的四次独立旧档读取没有复现，最终在可玩目录按顺序复测主场景和四个专项也未复现，具体对象仍未确定。详细日志还包含导入器对部分 glTF 未声明步长的警告。模型能渲染，暂未批量改动源资产。
- 供暖站厂房仍未开放，夜归尚需真人判断转弯处的可读性和第一场遭遇的压力。建议下一轮先做锅炉房后门、室内热源、工具柜，核对隔墙听觉和炉前积雪。

## 工程交接

代码位于 `tools/north_lab`，带素材版本在 [审核目录](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/)。隔离测试目录为 [north_p3m](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3m)，改动前脚本留在 backup。新版本沿用版本号 4，增加可选的 `street.guide_power` 和 `infected.works`。四季巡览追加第七站，既有编号不变。旧发行包没有覆盖。

复测先为进程指定空的 APPDATA 和 LOCALAPPDATA，再进入带素材的工程目录运行 Godot 4.8。主回归使用 `--headless -- --check`。专项用 `--headless --script res://verify_night_walk.gd -- --return`、`--headless --script res://verify_climate.gd -- --seasons`，纸图和炉火使用原有独立脚本。
