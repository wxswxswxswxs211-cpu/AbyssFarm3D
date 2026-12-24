# 北岸 P3K · 雪夜回家

2026-12-24　｜　Godot 4.8 Forward+　｜　本机审核工程

## 五分钟试玩

**[双击四季巡览](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/Season_Preview.cmd)**　从 14 号楼前的冬日下午开始。身上穿绿外套、加绒长裤、针织帽、防寒手套和皮靴，口袋里放了夏装、运动鞋、街区图和生火材料。巡览不读写生存档。收起背包或纸图后再用功能键。

| 按键 | 试法 | 看什么 |
| --- | --- | --- |
| F1 | 在同一地点切换春、夏、秋、冬 | 留住当前天气类型，重设季节的典型地表。在降水天气切换夏冬，看雨变成雪。 |
| F2 | 依次切换晴、多云、阴天、降水、浓雾 | 观察路灯能见度、树梢、玻璃窗外与天空。切换后仍有自然天气变化。 |
| F3 | 切到日出附近、午后、落日前或夜里 | 去管桥东侧朝西看夕阳，西侧朝东看晨光。晴天看日轮，多云看霞光。 |
| F4 | 楼前 → 二层炉子 → 输电塔 → 供暖站西望 → 管桥东望 | 在输电塔旁比较冰面和厚雪，从雪堆回到车道再松开方向键。 |
| Tab | 右侧换衣，左上看天气，右下看体温与衣物 | 冬天先换短袖，过一会儿再穿回外套。盛夏穿厚衣跑动，观察出汗和水分。 |

第一次按 F4 会站在二层炉前。打开 Tab，依次点「放入短枝」「加木材」「点燃 / 熄灭」。退出背包让时间流动，再打开对照室温。点燃前后分别观察近炉、远离炉子和下楼的差别。背包、纸图和暂停菜单会暂停模拟。

**[正常生存入口](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/启动审核.cmd)**　普通开局仍是薄衣。沿站前街往北到路障左转，顺着供暖管道找到 ДОМ 14。在屋外用压水井会引来车库附近的巡逻者。靠近并按 F 开门，沿 16 级楼梯走上二层。东户 04 室的玄关有白色绷带，卧室有药瓶和床尾的加绒长裤，裁缝间有蓝衬衣、剪刀和火炉。西户关闭。拾取纸图后用 M 和 Home 定位，楼层图随位置更新。普通模式适合测试巡逻、伤势和存读档。

## 季节如何影响路线

- **年历**　每个游戏分钟对应一秒游玩时间。7 天一季，28 天一年，连续游玩约 11 小时 12 分。沿用旧档冬初短暂回暖的开局。N 是审核用的昼夜快进，跨午夜会推进日期，不补算跳过时段的消耗和降水。
- **季节差异**　夏季正午偏热、白天较长，秋季果树补充最快，冬季果实恢复最慢，低温还会延缓果实变化。春季承接冬末的余雪。晴天、阴天、多云、雾和降水按季节加权，雨后清晨更容易出现雾。
- **地面**　降水时按当地气温区分雨雪。雨水或融雪在低温下结冰，冻雾也可能增加薄冰。鞋底和步态影响制动，Ctrl 慢走或蹲下更稳。雪深上限 36 厘米。路肩雪堆减速、增加冲刺消耗并沾湿鞋子。皮靴比运动鞋更适合涉雪。
- **感染者**　以冬季无雪时为 1.00，春秋为 1.08，夏季为 1.17。三类地面感染者在最厚积雪时再减速 6%。腿伤继续单独计算。浓雾压缩观察距离，听到枪声或压水声仍会追查。
- **保温**　屋内挡风、缓和温差，寒夜没有供暖仍会失温。厚衣、帽子、手套、长裤和鞋分别计入保温。打湿会削弱效果。生火约 28 秒可积满余温，熄火后约 100 秒散尽。热量随距离衰减，受视线和楼层限制。盛夏捂得太厚会出汗、加快脱水，体温过高会伤血。
- **存档**　保存年内日期、预报随机状态、天气、雾、积雪、结冰、地表湿度、炉火余温和东户门。P3J 的 9 座炉子按原顺序保留，追加一座冷炉。旧位置若与新楼梯或信箱重叠，就近移至门厅通道。只读加载不会自动改写原档。

## 实机与测试

本机截图取自 Godot 实时渲染，图中部分镜头为固定位置对比，未经过图片生成或重绘。路径仅在当前机器有效。

[四季公路](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/forest.jpg) · [居民楼四季](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/year.jpg) · [朝霞、晚霞、浓雾与夜晚](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/skies.jpg) · [管桥日落](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/plant_sun.jpg) · [窗外落雪](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/view_look.jpg)

[裁缝室与楼梯](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/floor.jpg) · [楼层纸图](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/upper_map.jpg) · [冬装与炉子操作](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/tour_stove.jpg) · [点燃火炉](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/tour_fire.jpg) · [长袖持枪](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/coat_romero.jpg) · [短袖持枪](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/shirt_romero.jpg)

| 检查 | 结果 | 复验 |
| --- | --- | --- |
| [完整回归](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/shared-final.log) | 1048 项通过 | 在带素材工程目录运行 `--headless -- --check` |
| [巡览与年历](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/verify_climate.log) | 26 项通过 | 使用空测试用户目录，运行 `--headless --script res://verify_climate.gd -- --seasons` |
| [纸图](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/verify_north_paper.log) / [炉火](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/verify_stove_saves.log) | 205 项 / 23 项通过 | 两个独立脚本回归 |
| [实际 P3J 存档副本](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3k/proof/legacy.log) | 6 项通过 | 原 122 件物品位置不变，新增 5 件，共 127 件。实走开门，F5 保存秋雾，F9 恢复。 |

年历专项按一分钟一步推进 40,320 步，检查自然降雨、降雪、浓雾、晴、多云、阴天和跨年连续性。该专项只加速天气，未连续运行一整年角色、战斗和渲染。正式存档、历史试玩包与素材目录均未替换。

## 已修复与待验证

1. 旧 N 键回拨同一天，反复跳夜会卡住季节。现在跨日只推进日期，保留路况。修复室内直接停掉整片降水导致窗外晴空的问题。屋顶遮挡用平面范围裁剪粒子，角色受淋仍按头顶射线判定。
2. 修正外套保温但手臂仍裸露、手套与枪械袖口间露出肤色的问题。基础男女模型与 M4、Romero 手臂接入换装。其他整套导入造型仍保留各自的服装网格，有保温计算，外观需按预设逐件适配。
3. 新增异常体温、衣物湿度、鞋底状态、降水冲突和余温校验。打包脚本收集工程根目录的着色器。未重新导出独立包。
4. 雪堆采用地表位移和行走阻力，不改变角色碰撞高度。冰面目前影响步行，车辆轮胎、轮辙和可变形脚印留待后续。地图共用一个天气场。新增建筑时需要同步屋顶遮挡和室内判定。
5. **后续建议**　真人先试开局短袖能否抵达热源，再试雪地转向、雨夜打水与夏季追击。优先改进冰面提示、背风处和避寒点分布，再扩展局地天气与车辆抓地力。历史退出资源警告继续跟踪，脚本通过不代表已完成人工验收。

## 取材与调校

低角度暖光参考[英国气象局对日落色彩的说明](https://weather.metoffice.gov.uk/learn-about/weather/optical-effects/why-is-the-sky-blue)。冻雾形成暗冰参考[美国国家气象局](https://www.weather.gov/safety/fog-freezing)。雪地明暗参考[美国国家冰雪数据中心的反照率说明](https://nsidc.org/learn/cryosphere-glossary/albedo)。衣物保温与出汗的取舍参考[美国 NIOSH 的寒冷环境资料](https://www.cdc.gov/niosh/bulletin/2021/cold_ppe.html)。年历长度、温度曲线、刷新率和感染者速度均为游戏设计参数。
