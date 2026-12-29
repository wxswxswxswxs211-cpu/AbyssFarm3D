# 北岸 P4C · 东街步态与脚步声

2026-12-26　[总任务书](北岸开发总任务书_20261226.md)　[上一轮](北岸P4B东街商铺与住宅.md)

[已打包的 P4C](E:/codex/TISHINA_work/Playtests/TISHINA_P4C_EastStreet.zip)　[有声对照](E:/codex/TISHINA_work/Playtests/P4C_跑步与脚步声.mp4)　[本地日志](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p4c/proof)

从 01 试跑与饮水进入，按 W、Shift、Ctrl 比较普通跑、冲刺和慢走。起跳后应只在落地时听到一次重音。左键长按喝水，按 2 换已开罐的食物。F6 切换两名追击者，右后方旅行车可试乘降。以上物品和追击开关仅供这条练习路线使用。

## 复现、改动与边界

- **DR01–02**。之前食物和水的入口分离。八种满水容器复用食物的 0.52 秒左键长按阈值。阈值前松开、换手持或开背包可以撤销，吞咽前 Esc 仍可中断。吞咽后原槽保留空瓶，井边 F 取水。
- **MV01**。旧动作髋部上下位移过大，整条腿与躯干一起被抬升。按脚踝目标解髋膝角度，缩短腾空。原地采样一周期，冲刺髋部峰谷差从 9.08 厘米降至 5.30，头部从 9.69 降至 5.80。两种基础人物各测 129 个姿态。对照视频右侧为本轮，声轨来自新版脚步总线，慢放部分按落点重排。
- **跑步声追加项**。旧单声道播放器复用走路样本，变速时会截掉尾音。现有地表录音保留，再叠加原创的 7 个鞋底冲击和 4 个衣料声，三个轮换通道分别承接每层。负重增大衣料声，积雪削弱冲击。港区柏油路用硬路面声。静止、空中、乘车不触发，未扩大感染者听觉范围。测试中 60 Hz 的第 0、19、37、55、73、91、110、128 帧左右交替落地。
- **VA01**。车身图集透明区被画成白色。仅对东街七辆同型车对应的车身表面启用透明裁切，保留车轮。街车的机盖、行李舱与驾驶能力另列任务。
- **VH06**。受击结算以前未排除乘员。近身命中与最终伤害入口都检查座位，驾驶位与三个乘客位均覆盖。下车后恢复受击，天气与生理消耗照常计算。

## 工程核验

Godot 4.8，隔离存档。图形检查另存开局、蓄力与饮用画面。解压后比对 23 个文件，Windows 包以 Forward+ 进入东街 180 帧，退出码为 0。独立包另跑主流程 1324 项，未计入下表。鼠标手感、混音与眩晕程度仍待玩家体验。

| 回归入口 | 检查 |
|---|---:|
| `-- --check` | 1324 |
| `-s verify_crossing.gd -- --quay` | 86 |
| `-s verify_car_storage.gd -- --quay` | 138 |
| `-s verify_steps.gd -- --quay --crossing` | 72 |
| 图形 `-s verify_preview.gd -- --quay --crossing` | 12 |
| `-s verify_quay.gd -- --quay` | 129 |
| `-s verify_motor.gd -- --motor` | 158 |
| `-s verify_arcade.gd -- --quay` | 124 |
| `-s verify_court.gd -- --quay` | 36 |
| `-s verify_civic.gd -- --port` | 139 |
| `-s verify_port_patrol.gd -- --coast` | 115 |
| `-s verify_ward.gd -- --ward` | 188 |
| `-s verify_dock.gd -- --dock` | 111 |
| `-s verify_port.gd -- --port` | 80 |
| `-s verify_coast.gd -- --coast` | 199 |
| `-s verify_home06.gd -- --home06` | 135 |
| `-s verify_freight.gd -- --quay` | 79 |
| `-s verify_freight_hits.gd -- --quay` | 81 |
| `-s verify_shutters.gd -- --quay` | 116 |
| `-s verify_cedar.gd -- --cedar` | 117 |
| `-s verify_climate.gd -- --seasons` | 32 |
| **合计** | **3471** |
