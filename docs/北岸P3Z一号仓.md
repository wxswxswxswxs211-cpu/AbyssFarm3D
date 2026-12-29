# TISHINA · 一号仓

2026-12-26　P3Z　[本地试玩](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/Quay_Preview.cmd)　[港湾东街路线](北岸P3Y港湾东街.md)　[白皮书](北岸生存体验白皮书.md)

## 先看门，再选退路

从港湾东街驾车西行约 140 米，右转到一号仓。也可以在起点按 **F** 下车，再按两次 **F4** 到门前。左边是维修间，右边车道通向后场。三扇卷门初始全开，保留原来的驾车路线。

| 场景 | 操作与观察 |
| --- | --- |
| [门柱开关](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3z/proof/switch.jpg) | 在门内外都能对准黄色开关按 F。门闭合后也能直接对准门板升起。 |
| [卷门抬升](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3z/proof/raising.jpg) | 升降中可再次按 F 反向。有人、活着的感染者或旅行车挡在门下，门会回升。 |
| [仓内视角](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3z/proof/inside.jpg) | 在试玩模式按 F6 开关巡逻。卷门声会惊动附近的感染者。靠近工作台前先确认维修间是否安全。 |
| [后场](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3z/proof/yard.jpg) | 仅关临街两门时，追兵仍能绕过仓库东墙从后门进入。 |
| [三门关闭](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3z/proof/sealed.jpg) | 仓顶始终挡雨雪。关门能减轻冬季降温，也能缓解暑热。仓内没有自动供暖。 |

## 四季实测

在同一仓口、同一时刻切换季节并开启降水，记录室外气温和仓内估算环境温度。最后一列是沿仓前空地步行两秒的距离。数值用于比较天气、开口和步速对游戏的影响。

| 季节 | 室外 | 三门全开 | 只开车道前门 | 全关 | 步行距离 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 春 | 12.7 ℃ | 12.9 ℃ | 13.4 ℃ | 13.8 ℃ | 5.71 米 |
| 夏 | 27.7 ℃ | 27.1 ℃ | 25.9 ℃ | 24.9 ℃ | 5.71 米 |
| 秋 | 7.7 ℃ | 8.2 ℃ | 9.3 ℃ | 10.2 ℃ | 5.71 米 |
| 冬 | −8.3 ℃ | −6.9 ℃ | −4.0 ℃ | −1.6 ℃ | 4.52 米 |

## 实现与复测

- [卷门控制](../tools/north_lab/quay_shutters.gd) 按真实抬升高度改变通行净空和通风系数。门板随动，金属横条保持等距。电机摩擦音由本地生成，起停声用已有金属采样。还需真人复核音量、门缝和多人挤在门下时的体验。
- [一号仓巡逻](../tools/north_lab/quay_patrol.gd) 复用港区感染者的感知、受击、追逐和伤亡记录。维修间、前场与后场各有一名。门在追逐中降下时，感染者会根据最后听见或看见的位置重新选路。正常生存离开仓库前往食堂再返回，死亡与残肢状态保留。
- 存档中的 `port.shutters` 保存每扇门的目标方向和当前高度。读旧档时若没有这组数据，三门默认全开。专项测试比较读档前后的旧文件内容，并检查非法高度、半开读档、跨区卸载与返回。
- 在带素材的审核目录，用独立空配置运行 Godot 4.8，参数为 `-s verify_shutters.gd -- --quay`。[专项日志](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3z/proof/live-shutters.log) 共 116 项通过。另有 [东街原有路线](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3z/proof/live-quay.log) 127 项、港区巡逻 115 项、医院 188 项、食堂 111 项、气候 32 项、港区 80 项、车辆 158 项、海岸 199 项和主回归 1,324 项。合计 10 组 2,450 项自动检查通过。
- 本次只更新本地审核版及源码。C03 中的开箱、搬运、装车和破箱引警仍待开发。现有医疗箱交付流程保持独立。
