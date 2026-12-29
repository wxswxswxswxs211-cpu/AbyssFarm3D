# TISHINA · 港湾东街

2026-12-25　P3Y　本地审核版　[白皮书](北岸生存体验白皮书.md)　[启动试玩](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/Quay_Preview.cmd)

## 驾车进城，再上南坡

1. 从 11 号站方向朝西开。**W / S** 前进和倒车，**A / D** 转向，**空格** 刹车，**H 或 V** 切换驾驶视角。两旁的住宅、停车带和修理棚能帮助你判断位置。
2. 经过二号仓和路边的黑色 BMW 后减速。在距起点约 140 米处右转。认准 **СКЛАД 1**，从标有 **ПРОЕЗД** 的右门开进去，可以穿到后场。
3. 停稳按 **F** 下车。左边的 **РЕМОНТ** 维修间有一张亮着灯的工作台，可以拿到绷带、饮用水和金属打火机。按 **Tab** 打开任务页，喝水后可以保留空瓶。
4. 回到公路，穿过对面住宅区，沿红白路标上山。步行按 **F4** 能依次到停车带、仓前、步道、眺望点、医院、11 号站、食堂，再回到东街。按 **F1** 换季，**F3** 换时段。

试玩入口采用隔离配置，开局坐在已检修并加油的车内。正常生存保留原出生点及检修、加油要求。

## 沿途实景

| 地点 | 本机截图 |
| --- | --- |
| 东街起点 | [跟车](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3y/proof/initial.jpg) · [车内](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3y/proof/wheel.jpg) |
| 住宅与底商 | [夏季街景](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3y/proof/summer.jpg) · [冬季街景](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3y/proof/snow.jpg) · [内院俯视](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3y/proof/yard.jpg) |
| 二号仓至一号仓 | [停放车辆](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3y/proof/park.jpg) · [入口](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3y/proof/entrance.jpg) · [维修间](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3y/proof/lift.jpg) |
| 南坡 | [山径入口](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3y/proof/trail.jpg) · [俯瞰街区](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3y/proof/view.jpg) |
| 旅行车 | [正面](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3y/proof/front.jpg) · [侧面](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3y/proof/side.jpg) · [车尾](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3y/proof/tail.jpg) · [六处打开](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3y/proof/doors.jpg) |

## 与白皮书对照

| 项目 | 本次已接入 | 后续还要做 |
| --- | --- | --- |
| C01 生活街 | 医院至 11 号站一带采用 URBAN 的八款模型，新排 24 栋住宅。七组底商门面配雨棚、信箱、电话亭、停车标线和过街通道。 | 新住宅和底商只有外景。逐步开放商铺和公寓，再延伸到食堂、船厂。 |
| C03 一号仓 | 46 × 27 米仓库开放维修间和前后贯通的车道。室内可避雨、取物。 | 卷门尚不能开关。继续做搬箱、装车、破箱声引来巡逻和跨区货物保存。 |
| V04 / V05 旅行车 | 从原车拆出车壳、四门、前盖、尾门，保留像素贴图、检修、燃油和车内双表。另有 13 辆带碰撞的停放车辆，含 7 辆雷诺、4 辆旅行车、1 辆 BMW 和 1 辆保时捷。 | 路边和维修棚里的车不能驾驶。还要逐座检查膝盖、内衬和门缝。 |
| N01 林缘 | 街区布置 83 棵树。南坡按地形生成 948 个新增树位，沿山径留出视线，配低灌木、草丛和碎石。 | 继续检查四季林冠变化与远处地块切换，补倒木、采枝和藏身点。 |

## 复测与接手

本地使用 Godot 4.8。11 组共 **2,414 项自动检查通过**，其中东街 127、主回归 1,324、医院 188、车辆 158、港区 80、海岸 199、气候 32、食堂 111、巡逻 115、车厢 73、仪表 7。车厢测试使用 Forward+。玩家手感和所有座位的穿插仍需真人确认。

- [路线测试日志](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3y/proof/live-quay.log) 记录了两次驾驶。先直行约 131 米、刹车并下车搜寻。第二次从同一起点连续开过约 203.6 米，包含减速、右转、穿过前后门。步行上山实测爬升 36.54 米，能沿同一路线返回。
- 旧档中与新障碍冲突的车辆、乘员、角色和掉落物会在读入时避让。校验旧文件字节保持不变，并检查新档读回后已取物资不会重新出现、空水瓶不会自动装满。测试使用隔离目录。
- [街区脚本](../tools/north_lab/quay_lane.gd) 负责建筑布局、停车和旧档迁移。[维修棚](../tools/north_lab/quay_service.gd) 负责车道、工作台、物资和任务。[南坡](../tools/north_lab/quay_ridge.gd) 负责林木与路径。[专项测试](../tools/north_lab/verify_quay.gd) 在带素材的审核目录运行，参数为 `--headless -s verify_quay.gd -- --quay`。
- [楼房转换](../tools/north_lab/pipeline/prepare_port_blocks.py) 读取原有 URBAN.zip 并生成 port_urban.glb。[车辆转换](../tools/north_lab/pipeline/prepare_quay_cars.py) 通过 Blender 读取 psx-sedan-car-jonniemadeit、psx-low-poly-car-renault、bmw-m3-gtr-psx-style-mw-2012-java、porsche-911-carrera-993-gt2psx-style 四个压缩包。脚本开头列有调用方式。四份转换成果保存在本地审核目录的 art 下，原压缩包保持不变。
