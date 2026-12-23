# 北岸 P3C 模型检查

2026-12-23 · 站前街源素材 · 对应需求 004、006、010

**178 份 GLB，177 份导入 Blender，2 份有结构错误。** 冬树是空场景，奶牛能导入但有无效贴图坐标。38 名幸存者均有蒙皮，关节顺序与伊利亚一致。检查只读，覆盖含新帽子的开发目录。打包时的贴图压缩、资源剔除和游戏里的材质覆盖另验。

## 优先处理

| 类别 | 实测结果 | 复核位置与建议 |
| --- | --- | --- |
| 源文件错误 | `tree02_winter.glb` 仅 132 字节，无网格，未发现街区脚本直接引用 | 从试玩包排除，后续布景用有网格的冬树 |
| 源文件错误 | 奶牛预览 `cast_14_00` 的 `COWcas`、`COWcas01–03` 共 7,808 面，材质指定 `texCoord=-1`，模型部件没有 UV | 在 Blender 补 UV 或给这四件指定纯色材质，重新导出后看四蹄 |
| 角色与握持 | 梅丽尔 `cast_11_00` 有 101 / 746 个零面积三角，静态宽度仅 0.722 米。左右手骨权重超过 0.1 的顶点均为 0。鬼面 `cast_02_00` 左右手分别为 24、2 个 | 优先看第三人称握斧、持枪、格挡，复核手臂重映射和手腕权重。骨架名称相同无法保证手会跟着动 |
| 角色材质 | 侦察员 `cast_09_00` 无贴图，18 个材质的 RGB 全为 0.8。调整前正侧面截图均可见白模 | P3C 在运行时恢复分区配色。复查选人、背包和街区的面罩及衣服，源文件仍会报警 |

## 比例、造型与贴图

- **帽子**　`watchcap` 为 412 个三角，全部使用同面一致的顶点法线，最长贴图边 128 像素，无零面积面。源尺寸宽、深、高约 20.8、25.5、15.0 厘米。旧 `knit` 有 744 面，其中 16 个零面积。
- **头部**　38 份角色静态总高 1.791–1.811 米。取最高点下方 12 厘米内所有顶点的包围盒中心，沿 glTF Z 轴相对头骨位置从 −15.56 厘米（`cast_12_07`）到 +19.95 厘米（`cast_12_13`）。该范围含发型和头盔，适合挑选复测样本。不能统一套用一个前后偏移。
- **折面与面数**　34 人的同面一致法线比例低于 10%，需检查实际光照下的折面感。超过 5,000 三角的文件有奶牛 16,525、M4 14,814、Romero 14,141 和特勤队员 5,342。两把枪均含第一人称手臂，分别有 7、9 段动画。伊利亚和米拉各有 22 段动画，均有 `Forearm`、`Gloves` 材质。
- **场景**　`book_case` 有 4 个同索引重复面，Blender 导入后由 224 面降至 220 面。另有 7 个文件共 170 个零面积面，除梅丽尔和旧针织帽外，`sling1`、`sling2`、`crt`、`fridge2`、`home` 各有 32、14、3、2、2 个。最长边超过 20 米的仅两栋建筑，`Building_1` 为 22.62 米，`Building_11` 为 26.59 米。街区按目标高度缩放，源尺寸不能直接当作场景高度。
- **纹理**　5 种植被按 `district.gd` 指定的外部 PNG 读取成功。22 个文件的贴图长边超过 1,024 像素。急救包、药瓶和药片各内嵌一份完全相同的 4,096 × 4,096 贴图，单份 134,439,124 字节。磁盘体积和显存占用须分别衡量。

## GPU 实机待核对

1. 用近景和侧面看极端样本 `cast_12_07`、`cast_12_13` 及带夜视镜的特勤队员。轮换身高、发型和面罩，检查帽沿遮眼、穿头、头发外露和低头时悬空。
2. 切换第一、第三人称，慢放 M4 换匣、Romero 装弹和斧头格挡。检查掌心与握柄、袖口、机瞄视线和相机近裁剪。分别测梅丽尔和鬼面。
3. 在相同机位比较室外阴天、室内暖光和夜间。看折面阴影、植被透明边缘、医疗品缩图后文字、书柜闪面。记录进入商店与连续切换武器时的帧耗时、显存峰值。本次未测 GPU 性能或完整动作组合。

## 复跑与日志

从仓库根目录运行[检查工具](../tools/audit_north_glb.py)，需要本机 Blender 和对应版本的独立素材目录。下列路径按本次环境填写。

```powershell
$blender = 'E:/SteamLibrary/steamapps/common/Blender/blender.exe'
$art = 'E:/codex/AbyssFarm3D_AssetReview/TISHINA_P3/tools/north_lab/art'
& $blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python tools/audit_north_glb.py -- $art |
    Select-String '^NORTH_'
$LASTEXITCODE
```

本次退出码为 `1`。遇到错误或缺失关键资源时，工具会继续检查余下文件，最后以非零状态退出。每个文件输出一行 `NORTH_GLB`，超过或等于 1 MB 的跨文件重复图另列 `NORTH_SHARED`。面数、尺寸、法线和权重的筛选值只用于安排复核顺序。

<details>
<summary>本次错误、重点角色、新帽子和汇总原始日志</summary>

```text
NORTH_GLB {"animations": 0, "crown_xz_m": [-0.0, -0.0301], "duplicate_faces": 0, "file": "cast_09_00.glb", "flat": 0, "invalid_uv": [], "materials": 18, "max_texture": 0, "no_material": 0, "size_m": [1.294493, 0.292661, 1.8], "skinned": true, "source_triangles": 2000, "top_above_head_m": 0.24175, "triangles": 2000, "warnings": ["uniform_base_color", "few_flat_triangles"], "weighted": {"hand_l": 155, "hand_r": 157, "head": 139, "pelvis": 204}, "zero_area": 0}
NORTH_GLB {"animations": 0, "crown_xz_m": [0.0383, -0.0612], "duplicate_faces": 0, "file": "cast_11_00.glb", "flat": 445, "invalid_uv": [], "materials": 24, "max_texture": 256, "no_material": 0, "size_m": [0.721833, 0.573667, 1.799999], "skinned": true, "source_triangles": 746, "top_above_head_m": 0.24175, "triangles": 746, "warnings": ["zero_area", "weak_hand_binding"], "weighted": {"hand_l": 0, "hand_r": 0, "head": 557, "pelvis": 317}, "zero_area": 101}
NORTH_GLB {"animations": 0, "duplicate_faces": 0, "error": "invalid base color UV reference", "file": "cast_14_00.glb", "flat": 30, "invalid_uv": ["COWcas", "COWcas01", "COWcas02", "COWcas03"], "materials": 2, "max_texture": 512, "no_material": 0, "size_m": [0.594915, 1.896168, 1.14], "skinned": false, "source_triangles": 16525, "triangles": 16525, "warnings": ["over_5000_triangles"], "weighted": {}, "zero_area": 0}
NORTH_GLB {"error": "ValueError: empty scene", "file": "tree02_winter.glb"}
NORTH_GLB {"animations": 0, "duplicate_faces": 0, "file": "watchcap.glb", "flat": 412, "invalid_uv": [], "materials": 1, "max_texture": 128, "no_material": 0, "size_m": [0.207926, 0.255004, 0.150276], "skinned": false, "source_triangles": 412, "triangles": 412, "warnings": [], "weighted": {}, "zero_area": 0}
NORTH_RESULT {"blender": "5.3.1", "check_source_scale": 2, "duplicate_faces": 1, "errors": 2, "external_textures": 5, "few_flat_triangles": 34, "files": 178, "imported": 177, "imported_triangles": 150253, "missing": [], "over_5000_triangles": 4, "source_triangles": 150257, "survivors": 38, "texture_over_1024": 22, "uniform_base_color": 1, "weak_hand_binding": 2, "zero_area": 7, "zero_area_triangles": 170}
```

</details>
