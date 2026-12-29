# TISHINA · 车内储物与一号仓送货

2026-12-26　P4A　[启动港湾东街](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/Quay_Preview.cmd)　[上一轮卷门与巡逻](北岸P3Z一号仓.md)　[白皮书 C03、V05](北岸生存体验白皮书.md)

## 先试车内空间

进入预览时已经坐在白色旅行车里。按 **Tab**，左侧默认显示车内空间。把右边口袋中的地图拖进第一个车格，再把木材放在最后一格。开车去一号仓，停车按 **F** 下车，绕到车尾再按 **F**。等尾门升起，站在车尾按 **Tab**，地图和木材应该还在原位。

[打开尾门查看 18 格](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p4a/proof/storage.jpg)　[乘客视角](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p4a/proof/seated.jpg)　[三种专用位置](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p4a/proof/boot.jpg)

| 操作 | 结果 |
| --- | --- |
| 拖到空车格 | 存入该格，解除手持和快捷绑定，不占人物负重 |
| 从一个车格拖到另一个车格 | 空格移动，满格互换 |
| 双击车内物品 | 优先取回背包。背包满时尝试合适的空装备栏，再无空间就原样留车 |
| 拖回指定空格 | 支持背包、衣物口袋及匹配的装备位置 |
| 行驶中按 Tab | 暂停车辆、燃料消耗和世界时间，关闭后继续 |
| 从车外打开背包 | 仅在尾门开启且伸手可及时可取车内物品，隔墙、关门或走远均不可取 |

有物品的衣服或背包要先清空。普通物品采用格位存放，未在车厢里逐件生成三维摆件。背包格与车格之间不覆盖已有物品。木箱、急诊医疗箱与油壶另有实体固定位置，取放互不影响。车内双击不会直接食用或开火。

## 从一号仓到船厂食堂

1. 开车向西约 140 米，右转进一号仓。左侧维修间有绿十字吊牌和地面黄线，长桌左边有一只绿十字木箱。[维修间](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p4a/proof/hall.jpg)
2. 对准箱子按 **F** 开盖。瞄准物品按 **F** 或打开 Tab 从附近栏拖入背包。箱内有绷带和肉罐头。留一件物资，按 **G** 合盖，等合拢后再按 **G** 搬起。[开盖](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p4a/proof/goods.jpg)　[第一人称](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p4a/proof/hands.jpg)　[双手姿势](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p4a/proof/inspect.jpg)
3. 搬箱时可切换视角。对准车尾按 **F** 掀起尾门，升到位后按 **G** 把箱子放上隔板。下层左侧可用 **F** 存取急诊医疗箱，右侧可存取油壶。抬头按 **F** 关尾门。
4. 沿主路向东，过 11 号站，到船厂食堂停车。打开尾门按 **G** 取回木箱，抱箱按 **F** 开食堂门，在左边柜台旁的平地按 **G** 摆下。只要完整木箱在食堂里且仍有补给，就会显示送达提示。没有额外发放奖励或生成物品。[食堂收货处](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p4a/proof/canteen.jpg)
5. 另开一次预览，在仓前按 **F6** 开启巡逻。对着木箱挥拳、用刀或斧攻击也能取物。碎裂声会引起附近感染者警觉。只散落还没取走的物资。[破箱](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p4a/proof/broken.jpg)

## 存档与验证

普通生存沿用第 4 版存档。车内物品使用原有物品编号和 car0 至 car17 的唯一位置。读取时交叉核对车辆清单、物品位置、手持、快捷栏和地面掉落记录。旧版没有车格和货箱记录时，新车格为空，一号仓生成初始箱。迁移只操作解析后的数据。**Quay_Preview.cmd 使用独立预览，退出不保存**。

在独立空配置运行 Godot 4.8。三套专项使用参数 `-s 脚本名 -- --quay`，在带素材的审核目录启动。仓库仅跟踪脚本与说明。

| 自动检查 | 项数 | 主要覆盖 |
| --- | ---: | --- |
| [verify_car_storage.gd](../tools/north_lab/verify_car_storage.gd) | 138 | 四个座位、尾门、满格交换、背包满、燃料、枪械与任务物品、跨区、角色死亡、非法记录 |
| [verify_freight.gd](../tools/north_lab/verify_freight.gd) | 79 | 取走一件、抱箱读档、三件货同车、跨区返回、实际驾驶 515.29 米、食堂取出剩余物品 |
| [verify_freight_hits.gd](../tools/north_lab/verify_freight_hits.gd) | 81 | 拳刀斧、M4 弹道与隔墙、单次破坏、噪声、拾取 |
| 其他十组 | 2,450 | 主回归 1,324、东街 127、卷门 116、港区 80、巡逻 115、车辆 158、医院 188、食堂 111、气候 32、海岸 199 |
| 合计 | 2,748 | 13 组通过，重复复测不计入总数 |

本地试玩目录复测记录为 [车辆储物](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p4a/proof/live-storage.log)、[货箱运输](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p4a/proof/live-freight.log)、[攻击与警觉](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p4a/proof/live-hits.log)。截图来自 Forward+ 渲染，部分机位及物品为核对摆放而预设。玩家手感仍待验收。

当前支持一辆可驾驶旅行车和一只绿十字木箱。其余静态车和装饰木箱未接入。下一步可将物品位置扩展为车辆编号加格位，并继续开放沿线底商。
