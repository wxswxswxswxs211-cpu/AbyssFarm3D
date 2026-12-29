# 北岸 P3X · 船厂工人食堂

[启动船厂巡览](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/Dock_Preview.cmd) · [实机图](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3x/proof/P3X_Field.jpg) · [任务页](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3x/proof/x_tasks.jpg) · [夏季街景](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3x/proof/x_summer.jpg)

## 走过油罐区，到食堂歇脚

巡览从秋天下雨的午后开始，起点是 11 号加油站。按 Tab 选择「任务」查看七项目标。巡览使用临时配置，不读写生存存档。

1. 沿公路北侧路肩向东走约 270 米。过四座大油罐，在斑马线左手边找 **СТОЛОВАЯ** 招牌。
2. 对准门把手按 F，进门几步再回身关门。门檐能挡雨，关门还能减少冷风。室内没有炉子，冬天要留着厚衣服。
3. 在入口左侧的供餐台拿罐头和开罐器。打开背包，双击罐头开盖，再双击食用。右侧餐桌上有瓶装水，喝完留下空瓶。
4. 顺着过道走到写着 **КАССА** 的收银台，拿上金属打火机。去左后方船画旁的长椅按 F 坐下，休息至少一秒，按 F 起身。
5. 出门左转，向东穿过蓝色门架到南岸船厂码头。F4 可在食堂门口、码头、11 号站之间轮换，直接跳站不会补齐任务。

离食堂门口 55 米内按 F6 开关巡逻。试着在门外引出大厅里的感染者，再从街上把另一名引进来，比较开关门对追击的影响。普通生存模式会保留感染者的伤亡。

这段新街区使用 URBAN 模型。工人食堂可进入，八栋住宅目前仅有外观和碰撞。电话亭、工具柜和餐凳暂时不能交互，可休息的位置在后墙长椅。

## 复测记录

[船厂专项](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3x/proof/live-dock-X.log) · [主回归](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3x/proof/live-main-X.log) · [Forward+ 启动](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3x/proof/live-launch-X.log)

- 11 号站至码头连续步行 569.25 米，途中进入食堂完成补给和休息。全程没有跳站，没有检测到离地帧。追击、旧档、四季和 F4 测试分别设置起始位置。
- 相同路面步行两秒，春夏秋雨中约 5.70 米，冬季厚雪约 4.34 米。冬季室外 −8.30°C，开门时室内 −5.55°C，关门后 0.30°C。夏季室外 27.69°C，关门后 24.06°C。
- 普通模式以独立的 `dock` 字段保存门的开关目标和角度。仅对整套船厂记录均缺失的旧版 4 存档补齐四件物品。旧版 3 补全开罐和饮料标记。落在新墙体内的旧位置迁至路肩，车内角色保留座位。读取模拟旧档前后文件一致。残缺记录不自动补货。
- Godot 4.8 共 17 组、2,953 项自动检查通过。主回归 1,324，船厂 111，住宅 135，诊所 117，急诊 188，车辆 158，市政 139，港区 80，港区巡逻 115，海岸 199，区域图 63，检修院 23，暖屋 29，夜行 12，气候 32，纸图 205，旧炉档 23。审核目录复跑主回归和船厂专项并检查 Forward+ 启动，重复项未计入总数。真人试玩仍待验收。
- 复测时在带素材的工程副本为 APPDATA 和 LOCALAPPDATA 指定新的临时目录。从副本的 tools/north_lab 运行 Godot 4.8 控制台程序并传入 `--headless -s verify_dock.gd -- --dock`。不要使用玩家存档。
