# 北岸 P3N · 创建幸存者

2026-12-25 · Godot 4.8 · 本地带素材审核版

[试穿，不读写生存档](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/Character_Preview.cmd)　[正常生存](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/启动审核.cmd)

## 怎么试

1. 用 A、D 在伊利亚和米拉之间切换。两个角色分别记住本轮草稿，Ctrl+Z 撤销当前角色的上一步。用「随机外观」快速比较，再微调。
2. 选侧面，拖动身高、胖瘦和胸围。点「面部」固定近景，再调胸围，检查下颌和眼距。点「自动取景」恢复操作时的镜头切换。滚轮、拖动和正侧背三个角度都可用。
3. 按 Enter 进入街区，按 Tab 对照造型。试穿中可从短袖口袋取出帽子、背包和外套，观察长发、前臂纹身和冬装。F8 测试死亡重生。
4. 正常生存会继续已有角色，确认后不能重新捏脸。换衣、头发胡须生长和工具修剪仍然生效。重生时重新随机性别、五官、身材和着装，可能连续两次抽到相同性别。

## 可选项与实现

| 部位 | 选择与限制 |
| --- | --- |
| 五官 | 眼睛、眉骨、鼻形、耳朵、下颌各五档，五种肤色。两套头模分别修正下颌和颈线，眼窝、眼睑、耳廓单独调整。 |
| 身体 | 155 至 195 厘米，按厘米选择。胖瘦和胸围各五档。腿、脊柱、颈部、手臂按不同幅度改变关节距离，身体节点保持单位缩放。体重改变腰腹、髋部、腿围和前臂。胸围仅作用在上衣前部。 |
| 毛发 | 寸发、碎短发、齐肩直发、低马尾、斜分、中分、齐耳波波、高发髻、单侧长辫、层次狼尾。胡须可留短须、络腮胡、长须或剃净。 |
| 纹身 | 双环、潮汐、山脊、北星、船锚或无。覆盖两侧前臂，长袖遮挡。枪械第一人称使用独立手臂坐标。 |
| 初始服装 | 素色、海魂衫、旧校队、撞色插肩、巡线工、林地迷彩，另有六个染色选项。沿用短袖和短裤的槽位、容量和保暖数值。图案跟随衣料，掉落物沿用原折叠造型。 |

## 角色和存档

游戏仍使用版本 4 存档。仅当五个新字段全部缺失时识别旧造型。旧角色 0 至 37 按原性别映射为两套基础角色，保留原生命序号、身高和可用造型参数。新增五官及体重默认中档，纹身默认关闭。旧模型、贴图、历史试玩包保留，额外预设已退出创建和重生。读取本身不改写文件，后续正常保存会写入新格式。

原来的额外角色使用各自的整身混合形状，胸围并没有固定的解剖范围。现在直接在两套基础网格上为上衣、小腿和前臂增加细分，按材料与顶点区域建立独立形态。所有形态从同一个中性网格复制，避免共用可写顶点。身高修正先于握持求解执行。背包复制骨架时保留身高修正。不同身高落地后胶囊原点偶尔短暂低于路面，现用脚底支撑面校准攀爬起点，仍检测头顶空间。

## 实机与回归

[男角色](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3n/proof/studio0.jpg)　[女角色](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3n/proof/studio1.jpg)　[脸部近景](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3n/proof/portrait1.jpg)　[矮瘦](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3n/proof/body0.jpg)　[高壮](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3n/proof/body1.jpg)　[背包](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3n/proof/inventory.jpg)　[街区](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3n/proof/world.jpg)

- [主回归](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3n/proof/shared-final.log) 1,175 项通过。用两套骨架的形态、存档和交互测试替换旧版的 38 人逐个预览断言。覆盖全部旧编号、缺字段拒绝、装备和三个身高的矮台攀爬。
- [图形测试](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3n/proof/final-portrait.log) 4 项通过。固定 175 厘米、同一侧面机位、同一待机时刻、同一胖瘦，比较胸围两端的透明度轮廓。两人头部变化均为零像素，[伊利亚小档](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3n/proof/chest0_0.jpg) 与 [大档](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3n/proof/chest0_4.jpg) 的躯干差 523 像素，[米拉小档](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3n/proof/chest1_0.jpg) 与 [大档](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3n/proof/chest1_4.jpg) 差 791 像素。另验 195 厘米进入街区和背包预览。
- [迁移专项](E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/north_p3n/proof/legacyN.log) 12 项通过。在独立配置里读取 P3M 存档副本，对照源字节和物品，再变更测试副本中的五个旧编号进行迁移与回读。
- 夜归 12 项、四季 29 项、纸图 205 项、炉火 23 项均通过。另在 1200×675 和 1366×768 验证创建界面的控件位置与操作。
- 复测时进入有素材的独立工程目录，隔离 APPDATA 和 LOCALAPPDATA。主回归参数为 `--headless --quit-after 2900 -- --check`，图形测试参数为 `-s res://verify_body.gd -- --fitting`，后者需要图形设备。

以上为自动检查和渲染审阅。长辫、马尾跟随头骨，尚无独立物理模拟。建议真人重点看长辫背包、浓密胡须配高领、极端身材在伏地及双手持枪时的接触。
