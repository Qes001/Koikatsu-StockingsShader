# Stockings —— 半透明丝袜 / 蕾丝着色器

Koikatsu 用的半透明衣物着色器，两个版本共用同一套光学模型：

| Shader | 用途 |
|---|---|
| `StockingsPBR` | 完整 PBR（GGX + 各向异性 + sheen + SH 环境光）。打光正常时质感最好 |
| `StockingsFlat` | 低光照依赖。颜色主要由贴图与 Ambient 决定，方向光只轻微调制，不乘阴影衰减。黑色蕾丝、网纱在暗场景里不会糊成一团黑 |

- 引擎：Unity 5.6 内置前向管线（Koikatsu）
- 平台：d3d11
- 版本：1.9.0

## 原理

不透明度不是固定滑条，而是由光程推出：

```
cosv      = max(N·V, GrazingClamp)
grazing   = saturate((1 - cosv) * ThicknessGain)
thickness = ThicknessBase + grazing
T         = exp(-Density * thickness)          // Beer-Lambert 吸收
alpha     = min(1 - T + OpacityBias, MaxOpacity)
alpha     = lerp(alpha, 1, Solidness)         // 先把厚度结果拉实
alpha     = alpha * Alpha * lerp(1, 贴图A, TexAlpha) * lerp(1, ColorA, ColorAlpha)
```

视线越接近切线方向，穿过的纤维层数越多，越不透明、越暗；正对视线最透。多层网格叠加时混合会自动产生二次吸收，双腿交叠、内层再加一层袜子都会自然变深。

镜面：GGX + 菲涅尔 + Kajiya-Kay 各向异性（纤维方向光泽）+ 掠射 sheen。环境光取自光照探针的 SH。

`StockingsFlat` 把光照换成：

```
col = 贴图色 * Ambient
    + 贴图色 * 方向光 * N·L * LightInfluence
    + 各向异性 + sheen
```

`LightInfluence = 0` 时完全不受光照（纯自发光观感），`= 1` 时接近普通受光但仍保留 Ambient 下限。它没有 ForwardAdd pass，只吃主光，所以多光源场景下亮度更稳定。

## 文件

```
KKSP/
  StockingsPBR.shader            完整 PBR 版
  StockingsFlat.shader           低光照依赖版
  README.md
  参考面板对照.md                其他丝袜 shader 面板的原始读数 / 换算 / 等价配方
  UnityProject/                  打包工程（Unity 5.6.2f1）
  out/stockingspbr.unity3d       构建产物（两个 shader 同一个 bundle）
  zipmod/                        manifest.xml + abdata/chara
  KKSP_StockingsPBR.zipmod       成品
  preview_pbr.png                无贴图（空白）
  preview_pbr_bump.png           带蕾丝贴图 + 各向异性
  preview_alpha50.png            Alpha = 0.5 时的透明度
  preview_flat_bump.png          StockingsFlat 版本
```

## 安装

把 `KKSP_StockingsPBR.zipmod` 放进 Koikatsu 的 `mods` 目录，重启游戏。

材质编辑器的 Shader 下拉里会出现 `StockingsPBR` 和 `StockingsFlat` 两项。

## 使用

角色制作器 / H 场景 → 衣服材质 → MaterialEditor：

1. Shader 下拉选 `StockingsPBR`（正常打光）或 `StockingsFlat`（暗场景、黑色蕾丝）
2. 赋贴图：`MainTex`（本体颜色图案，alpha 用作镂空）、`BumpMap`（编织法线）
3. 调透明度与光泽（见下）

`Color` 默认是纯白，由贴图决定颜色；要整体压暗再调低它。

### 材质本来就没有贴图（KK 自带内衣 / 连裤袜）

像 `cf_m_panst_02` 这类原版材质，只有颜色没有 diffuse 贴图，切到本 shader 后有两点要注意：

- `MainTex` 为空时会取 shader 的默认纹理（中性灰 0.5），不会变成刺眼的白，但也不是黑的；
- **该透出的区域（镂空、破损、没有贴图的部分）靠 `Color` 的 A 通道控制**：`ColorAlpha` 默认 1，材质里 `_Color.a = 0` 的位置就会完全透出皮肤，不再是一片白；
- 想要黑色：把 `Color` 调到 `0.1 ~ 0.2` 左右（A 保持 1），想要更透再用 `Alpha` 或 `ThicknessBase` 压；
- 切换 shader 时 MaterialEditor 不会复制旧材质的属性，只会按 manifest 的 `DefaultValue` 覆盖。所以本工程**故意不给 `Color` 写 DefaultValue**，你原来材质里的 `_Color` 不会被强行改成白色。

如果切换后仍然整体发白，说明原材质的 `_Color` 本身就是白色且没有贴图，直接把 `Color` 调暗即可。

#### 无贴图时显示成「不透明白」（1.8.0 / 1.9.0 分两次修）

两个独立原因，都会让无贴图位置出现白色：

1. **`_Solidness` 内置默认值 0.9**（1.8.0 修）：manifest 是 0.35，而 shader Properties 里写的是 0.9。凡是没走 MaterialEditor 覆盖的路径（手动换 shader、材质拷贝、旧材质升级）拿到的都是 0.9，厚度算出的不透明度被强行拉到接近 1，再加上「无贴图 → 默认中性灰 0.5」，就是一片不透明白。已改为 0.35。
2. **`BackdropTint` 调成白色把皮肤乘爆**（1.9.0 修）：原来代码是 `toned = lum * BackdropTint * 2.0`，那个 2.0 是按 `BackdropTint = 0.5` 标定的。一旦 tint 被重置成 `1,1,1`，透出来的皮肤亮度直接乘 2 → 亮部（大腿正面、打光强的地方）整片变白。1.9.0 改成先归一化色相再加亮度，`1,1,1` 只代表「不变色」；亮度改由新的 `BackdropBrightness` 独立控制。

另外，KK 主光是 HDR（`_LightColor0` 常 > 1），浅色或无贴图材质容易被乘到过曝。这时压 `DiffuseIntensity` 到 0.5 ~ 0.8，比反复调 `Color` 更直接。

如果仍遇到这种情况，按下面这套值调，正面就会正常透出肤色：

| 参数 | 值 | 作用 |
|---|---|---|
| `Alpha` | 0.35 ~ 0.5 | 总闸门，先把整体压透 |
| `Solidness` | 0.2 ~ 0.35 | 不要把厚度结果往不透明拉 |
| `ThicknessBase` | 0.1 ~ 0.15 | 正对视线时的厚度 |
| `Density` | 2.0 | 吸收别太强 |
| `MaxOpacity` | 0.8 | 轮廓不要变成实心 |
| `Color` | 0.2, 0.2, 0.22 | 无贴图时颜色就是 `Color × 0.5`，不压暗会很白 |
| `ColorAlpha` | 1 | 让 `Color.a` 继续控制「该透的地方透」 |
| `BackdropStrength` | 0.5 | 把透出来的皮肤压成灰调，避免整片肤色发红 |

想让这些材质在暗场景里不发黑，再加 `Brightness 0.2 ~ 0.3`；站在阴影里整片发黑则把 `ShadowStrength` 降到 0.4。

#### 空白区域剔除（1.10.0，仅 `StockingsPBR`）

`MainTex` 上没有被图案覆盖的区域（贴图空白、镂空、没画东西的地方）可以按像素直接丢弃：该处完全不产生像素，露出下面的皮肤，**同时不参与任何光照、颜色、亮度、描边参数**（`Brightness`、`DiffuseIntensity`、`Color`、`SpecIntensity`、`BackdropStrength` 全部无效），效果等同于「这块面根本没有建模」。

三个判据各自独立，任一命中即丢弃，都在「贴图」分类里：

| 参数 | 默认 | 判据 | 用在什么情况 |
|---|---|---|---|
| `CutTexAlpha` | 0.02 | 贴图 alpha **低于**此值 → 丢弃 | 空白区是**透明**的（PNG 带 alpha）。默认值只吃掉近乎全透明的像素，不影响蕾丝的半透明边缘 |
| `CutTexLumaLow` | 0（关） | 贴图亮度 **低于**此值 → 丢弃 | 空白区被填成**纯黑**、alpha 却是 1 |
| `CutTexLumaHigh` | 1（关） | 贴图亮度 **高于**此值 → 丢弃 | 空白区被填成**纯白**、alpha 却是 1。白色丝袜要小心，比如设 0.95 会把 0.95 以上的白布也一起剔掉 |

关闭方式：`CutTexAlpha = 0`、`CutTexLumaLow = 0`、`CutTexLumaHigh = 1`，此时三个判据都不会触发，行为和 1.9.0 完全一致。

判据只看 `MainTex` 的像素，shader 没法区分「空白」和「本来就是纯白 / 纯黑的布料」，所以默认只开 alpha 判据。需要精确控制时用 `AlphaMask`（R 通道黑 = 完全透明）手涂遮罩更可靠；`MainTex` 为空时取的是 shader 默认中性灰（0.5），不会被这三个判据误杀。

## 参数

### 贴图

| 参数 | 默认 | 说明 |
|---|---|---|
| `MainTex` | white | RGB 本体颜色/图案，A 作为镂空透明度 |
| `Color` | 1,1,1,1 | 整体色调乘数。贴图已带颜色时保持白色 |
| `TexBrightness` | 1 | **贴图颜色亮度**，只乘 `MainTex` 的 RGB（不动 alpha）。贴图偏暗又不想动 `Color` 的 A 通道时用它 |
| `CutTexAlpha` | 0.02 | **空白剔除**：贴图 alpha 低于此值直接丢弃像素，见上文「空白区域剔除」 |
| `CutTexLumaLow` | 0 | 空白剔除：贴图亮度低于此值丢弃（黑底空白），0 = 关 |
| `CutTexLumaHigh` | 1 | 空白剔除：贴图亮度高于此值丢弃（白底空白），1 = 关 |
| `BumpMap` | bump | 编织法线贴图，质感的一半来自这里 |
| `BumpScale` | 1 | 法线强度，建议 0.5 ~ 1.5 |
| `NormalMap` | bump | 细节法线，叠加在 `BumpMap` 之上（whiteout blend），面板显示“法线贴图” |
| `NormalMapScale` | 1 | 细节法线强度 |
| `OcclusionMap` | white | 仅 PBR 版，R 通道做环境光遮蔽 |
| `OcclusionStrength` | 1 | 遮蔽强度 |
| `AlphaMask` | white | 透明遮罩，R 通道：黑 = 完全透明，白 = 交给厚度公式 |
| `AlphaMaskStrength` | 1 | 遮罩生效程度，0 = 忽略 |
| `AnisoMask` | white | 各向异性遮罩，R 通道乘到各向异性强度上 |
| `AnisoMaskStrength` | 1 | 遮罩生效程度，0 = 忽略 |
| `MatCap` | white | 材质球贴图，用视图空间法线采样 |
| `MatCapMask` | white | 材质球遮罩，R 通道 |
| `MatCapStrength` | 0 | 材质球强度，0 = 关闭 |
| `MatCapSize` | 1 | 材质球大小，越大图案越大 |

### 透明度

| 参数 | 默认 | 说明 |
|---|---|---|
| `Alpha` | 0.9 | **整体不透明度**，1 = 按厚度自动计算，0.5 = 整体更透 |
| `Solidness` | 0.35 | 把厚度算出的不透明度往 1 靠。0 = 纯厚度模型，1 = 几乎全实；不影响贴图/遮罩镂空 |
| `BackdropStrength` | 0.35 | **皮肤影响**：透出来的背景（也就是皮肤）被吃掉的量。0 = 真实皮肤原样透出，1 = 背景按 `BackdropTint` 压成灰调，肤色痕迹基本消失 |
| `BackdropTint` | 0.5,0.5,0.55 | 背景被替换成什么色调（灰蓝），配合 `BackdropStrength` 控制“皮肤色被吃掉”后的走向。**0.5 是中性**（只换色相、不改亮度）；1.9.0 起已归一化，调到 1,1,1 不会把皮肤乘成纯白 |
| `BackdropBrightness` | 1 | **透出来的皮肤亮度**。1 = 保持原亮度，< 1 压暗，> 1 提亮。以前这个系数写死为 2（只对 `BackdropTint=0.5` 合适），现在是独立参数 |
| `TexAlpha` | 1 | 使用贴图 alpha 作为镂空遮罩。贴图 alpha=0 处完全透明；设 0 则忽略 |
| `ColorAlpha` | 1 | **使用颜色的 alpha 作为透明度**。KK 原版材质常用 `_Color.a` 控制整体透明，启用后 `Color` 的 A 通道 0 = 完全透出皮肤 |
| `ThicknessBase` | 0.35 | 正对视线时的厚度。0.1 ≈ 超薄，0.25 ≈ 中厚，0.45 ≈ 厚天鹅绒 |
| `ThicknessGain` | 0.8 | 掠射角额外增加的厚度，越大边缘越早变实 |
| `Density` | 2.6 | 吸收密度，越大整体越实、越暗 |
| `GrazingClamp` | 0.12 | `N·V` 下限，防止侧面数値爆炸 |
| `OpacityBias` | 0.05 | 全局不透明度偏移 |
| `MaxOpacity` | 0.95 | 不透明度上限，1.0 时轮廓会变纯黑，0.8 ~ 0.9 更自然 |
| `EdgeDarken` | 0.4 | 边缘二次吸收的压暗程度 |
| `EdgePower` | 1 | **暗边过渡曲线**：`grazing = pow(1 - N·V, EdgePower) * ThicknessGain`。1 = 与旧版一致的线性过渡；2 ~ 3 = 暗边收在轮廓、正面更亮（更像厚丝袜）；< 1 = 暗边铺得很开 |

### 着色

| 参数 | 默认 | PBR | Flat | 说明 |
|---|---|---|---|---|
| `Smoothness` | 0.62 | ✓ | | 宽高光（亮带）的平滑度，越大高光越紧 |
| `SharpSmoothness` | 0.5 | ✓ | | **细高光平滑度**：第二层更窄的 GGX，`SharpRatio` > 0 时才有意义 |
| `SharpRatio` | 0 | ✓ | | **细高光占比**：0 = 只有宽亮带，1 = 全是细高光，中间值两层混合。丝袜 0.2 ~ 0.4 会在亮带里再出现一条锐利的高光芯 |
| `SpecIntensity` | 1 | ✓ | ✓ | **直射高光总强度**，一次乘在所有镜面项上；提亮高光别去改 `SpecTint` |
| `DiffuseIntensity` | 1 | ✓ | | **漫反射总量**。KK 主光是 HDR（常 > 1），浅色或无贴图材质容易被乘到过曝发白，用它压到 0.5 ~ 0.8；`StockingsFlat` 用 `LightInfluence` 起同样作用 |
| `Reflectivity` | 0.035 | ✓ | | **原生反射基准**（F0）。0.035 ≈ 尼龙/丝绸，0.06 ~ 0.1 = 更亮的化纤 |
| `EnvReflection` | 0 | ✓ | ✓ | **环境反射**：用光照探针 SH 沿镜面反射方向取环境色，掠射角按菲涅尔增强。KK 场景里通常 0.1 ~ 0.3，能补一点“布面反光” |
| `Metallic` | 0 | ✓ | | 保持 0 |
| `LightInfluence` | 0.35 | | ✓ | 方向光影响权重，0 = 完全不受光 |
| `AmbientColor` | PBR 0.06 / Flat 0.55 | ✓ | ✓ | PBR 里是环境补光；Flat 里是基础亮度，决定暗处可见度 |
| `AmbientBoost` | 1 | ✓ | | SH 增益 |
| `Brightness` | 0 | ✓ | ✓ | **暗环境提亮**：与光照无关的补光，直接加 `albedo × Brightness`。暗场景里丝袜发黑时给 0.15 ~ 0.4，白天场景保持 0 |
| `ShadowStrength` | 1 | ✓ | | **阴影强度**：0 = 完全忽略主光阴影（背光面也亮），1 = 正常受影。人物站在阴影里丝袜整片发黑时降到 0.3 ~ 0.6 |
| `SpecTint` | 0.45,0.45,0.5 | ✓ | ✓ | 高光染色 |
| `Anisotropy` | 0.4 | ✓ | ✓ | **各向异性强度**，纤维方向的横向光泽，0 关闭，1 ~ 1.5 效果明显 |
| `AnisoPower` | 40 | ✓ | ✓ | 各向异性锐度，越大高光越窄；丝袜 20 ~ 80，蕾丝 10 ~ 30 |
| `AnisoDir` | 0.2 | ✓ | ✓ | 各向异性方向：0 = 沿 U（横），1 = 沿 V（竖），中间值斜向 |
| `AnisoRotate` | 0 | ✓ | ✓ | **纤维旋转角度**（度，0 ~ 360）：在上面的方向基础上绕法线再转一圈。0 与旧版一致；模型 UV 走向不规则时用它把纤维对齐到大腿方向 |
| `SheenColor` | 0.5,0.51,0.58 | ✓ | ✓ | 掠射光泽颜色 |
| `SheenPower` | 3.5 | ✓ | ✓ | 光泽出现角度 |
| `SheenStrength` | 0.2 | ✓ | ✓ | 光泽强度 |

### 拉丝（程序化织物纹路）

这一层不是「亮丝」，而是**纱线粗细造成的双向明暗起伏**：亮处和暗处对称地分布在平均值两侧，整体亮度不变，所以看起来是面料本身的织纹，而不是浮在表面的白线。参考照片里的横向细纹就是这种结构。

```
p      = lerp(UV.yx, UV, StreakDir)      // p.x = 排布轴（垂直丝）, p.y = 沿丝
cell   = p.x * Density
tri    = 三角波(cell)                     // 硬线模式
hard   = smoothstep(1 - Width, 1, tri)    // 窄峰 -> 细线
soft   = 0.5 + 0.5 * sin(cell * 2π)       // 柔性模式 -> 平滑明暗
band   = lerp(hard, soft, Softness)
keep   = lerp(1, hash(...), Variation)    // 断口
band   = lerp(0.5, band, keep)            // 断口回落到中值, 不会撕开明暗
weave  = band * 2 - 1                     // -1..1
```

然后同时调制漫反射与高光：

```
albedo *= 1 + weave * StreakStrength            // 纱线粗细
spec   *= 1 + weave * StreakCut                 // 高光带里才明显
aniso  *= 1 + weave * StreakCut
```

| 参数 | 默认 | 说明 |
|---|---|---|
| `StreakEnable` | 0 | 总开关。0 时整段跳过，不付代价 |
| `StreakMask` | white | R 通道限制纹路出现的位置（比如只在大腿正面） |
| `StreakMaskStrength` | 1 | 遮罩生效程度，0 = 忽略遮罩 |
| `StreakDir` | 0 | 纹路走向，与 `AnisoDir` 同义：0 = 沿 U（横纹，照片那种），1 = 沿 V（竖纹） |
| `StreakDensity` | 500 | 纹路条数（每个 UV 周期内的条数）。丝袜 400 ~ 900，越密越像磨砂 |
| `StreakSoftness` | 1 | **0 = 窄峰硬线**（白丝高光丝），**1 = 平滑正弦明暗**（照片那种织物感） |
| `StreakWidth` | 0.35 | 仅硬线模式有效：单条线的粗细，0.02 ~ 0.15 是细丝 |
| `StreakLength` | 0.5 | 每段的长度（UV）。越大越连续，0.5 以上基本不断口 |
| `StreakVariation` | 0.1 | 随机程度：断口多少 + 每根纹路强弱差异。0 = 完全均匀 |
| `StreakStrength` | 0.18 | 漫反射的纹路幅度（±18%）。0.1 ~ 0.25 是织物，>0.5 变成明显条纹 |
| `StreakCut` | 0.5 | 高光/各向异性的纹路幅度。越高，高光带里的横向织纹越明显 |

具体材质用哪套值、怎么调、什么时候不该开，见下文「推荐参数：拉丝（织纹）」。

注意：纹路是纯程序化的，不参与 mipmap，密度过高又在远处看会高频闪烁；降低 `Density` 或用 `StreakMask` 只把纹路放在近景可见的部位。

### 渲染 / 描边

| 参数 | 默认 | 说明 |
|---|---|---|
| `Dither` | 0 | 抖动透明，需配合 `ZWrite=1`，可消除穿插闪烁 |
| `ZWriteMode` | 0 | 0 = 常规混合；1 + `Dither=1` = 稳定但轮廓有细噪点 |
| `CullMode` | 2 | 0/1/2 = Off/Front/Back，双面模型可用 0 |
| `LineColor` | 0.015,0.015,0.02 | 描边颜色 |
| `LineWidth` | 0 | 描边宽度，0 为关闭；需要 KK 风格描边时 0.005 ~ 0.02 |

## 推荐参数：黑丝 / 白丝

两套可直接照抄的配方，都是在 `StockingsPBR` 上调好的起点。贴图（`MainTex` / `BumpMap` / `NormalMap`）按材质本身给，其余照下面填。

### 黑丝

| 参数 | 值 | 说明 |
|---|---|---|
| `Color` | 0.10, 0.105, 0.12 | 冷灰，配合浅色贴图也能得到实黑 |
| `ThicknessBase` | 0.35 | 中厚 |
| `Density` | 2.6 | 吸收强，颜色实 |
| `MaxOpacity` | 0.95 | 轮廓几乎不透 |
| `Solidness` | 0.35 | 保留一点透，太实会显得像布 |
| `BackdropStrength` | 0.35 | 把透出来的皮肤压灰，避免泛红 |
| `BackdropTint` | 0.5, 0.5, 0.55 | 冷灰走向 |
| `Smoothness` | 0.62 | — |
| `SpecTint` | 0.45, 0.45, 0.5 | 暗调高光 |
| `Anisotropy` | 0.5 | 纤维光泽 |
| `AnisoPower` | 40 | — |
| `AnisoDir` | 0.2 | 偏竖纹 |
| `SheenColor` | 0.5, 0.51, 0.58 | 冷白掠射边 |
| `SheenPower` | 3.5 | 只在轮廓出现 |
| `SheenStrength` | 0.2 | 黑丝不宜太亮 |
| `AmbientColor` | 0.06, 0.065, 0.085 | 暗环境兜底 |
| `EdgeDarken` | 0.4 | 边缘二次吸收 |

### 白丝

白丝的主要问题是**过曝把褶皱压平**，所以第一优先是降 `Color`，其次靠 sheen 撑质感。

| 参数 | 值 | 说明 |
|---|---|---|
| `Color` | 0.7, 0.7, 0.72 | 最关键。白贴图 × 白 Color 会冲爆，压到 0.65 ~ 0.8 才看得出膝盖起伏 |
| `ThicknessBase` | 0.35 | — |
| `Density` | 2.2 | 白色吸收少，比黑丝低一点 |
| `MaxOpacity` | 0.9 | 留一点透更柔 |
| `Solidness` | 0.45 | 肤色不要混太多 |
| `BackdropStrength` | 0.2 | 太高会显得糊 |
| `BackdropTint` | 0.62, 0.62, 0.66 | 中性偏冷 |
| `Smoothness` | 0.8 | 高光收窄，膝盖出现亮带 |
| `SpecTint` | 0.9, 0.9, 0.95 | 亮高光与暗底形成对比 |
| `Anisotropy` | 0.7 | 白丝质感七成靠它 |
| `AnisoPower` | 30 | — |
| `AnisoDir` | 0.2 | — |
| `SheenColor` | 0.95, 0.96, 1.0 | 冷白珠光 |
| `SheenPower` | 2.2 | 覆盖面大一点 |
| `SheenStrength` | 0.75 | 白丝最出效果的一项 |
| `AmbientColor` | 0.10, 0.10, 0.12 | 暗部不至于死黑 |
| `EdgeDarken` | 0.15 | 白丝压边缘会显脏 |

### 白丝变体

- 想要更哑光、更像棉袜：`Smoothness` 0.5、`SheenStrength` 0.35、`Anisotropy` 0.3
- 想要更亮的高光袜（舞台/油光）：`Smoothness` 0.9、`SpecTint` 1,1,1、`SheenStrength` 1.0
- 想要更透的薄白丝：`Color` 0.8、`Solidness` 0.2、`MaxOpacity` 0.8、`BackdropStrength` 0.15

### 如果照抄后还是发白、没层次

说明 KK 主光对该材质过曝，两个办法：

1. 继续降 `Color`（每次 0.1，到 0.55 还没层次说明不是过曝问题）；
2. 换 `StockingsFlat`：`LightInfluence` 0.15、`AmbientColor` 0.6, 0.6, 0.63、`SheenStrength` 0.8，得到均匀的珠光观感。

## 推荐参数：拉丝（织纹）

拉丝调的是**面料本身**，不是高光特效：它是纱线粗细带来的双向明暗起伏，亮暗对称分布在平均值两侧，整体亮度不变。判定标准是「眯眼看像布，不眯眼看得见细纹；高光带里最清楚，暗部自然消失」。如果整块都能看见同样强度的纹路，说明 `StreakStrength` 太大。

### 使用步骤

1. 先按前面的配方把颜色、透明度、各向异性调好——拉丝是最后一步，不要用它救颜色或救亮度；
2. `3c 拉丝` 分组里勾 `StreakEnable = 1`，其余保持默认（`Dir=0`、`Density=56`、`Softness=1`、`Strength=0.18`、`Cut=0.5`），这组默认值就是参考图那种横向织纹；
3. 让 `StreakDir` 与 `AnisoDir` 指同一个方向。纤维走向和光泽方向对不齐时，会看到「两个方向的纹路打架」；
4. 调 `StreakCut` 决定高光里能看到多少织纹（细节），再调 `StreakStrength` 决定整体明暗起伏多强（存在感），两者分工不要互换；
5. 距离远或同屏角色多时把 `Density` 降到 35 ~ 45，或用 `StreakMask` 只在近景可见的部位开。

### 推荐值

| 材质 | Dir | Density | Softness | Strength | Cut | Length / Variation | 说明 |
|---|---|---|---|---|---|---|---|
| 黑丝（细密） | 0 | 90 | 1 | 0.12 | 0.35 | 0.5 / 0.05 | 纹路要淡，黑丝上过强会显脏 |
| 黑丝（明显针织） | 0 | 28 | 1 | 0.28 | 0.6 | 0.6 / 0.1 | 粗罗纹，远看有织物起伏 |
| 白丝（参考图那种） | 0 | 56 | 1 | 0.18 | 0.5 | 0.5 / 0.1 | 默认值直接用 |
| 白丝（哑光棉袜） | 0 | 110 | 1 | 0.1 | 0.2 | 0.5 / 0.05 | 高频低幅度 = 磨砂 |
| 白丝（油亮丝） | 0 | 70 | 1 | 0.06 | 0.9 | 0.5 / 0 | 主要靠高光被织纹切碎 |
| 连裤袜 / 加厚 | 0 | 40 | 1 | 0.22 | 0.55 | 0.5 / 0.15 | 厚面料可以更明显 |
| 蕾丝 / 网纱 | 1 | 30 | 0.3 | 0.1 | 0.4 | 0.2 / 0.7 | 镂空处不要有规律纹，配合 `BumpMap` |
| 尼龙高光丝 | 1 | 80 | 0 | 0.05 | 0.9 | 0.16 / 0.6 | `Softness=0` 硬线，只在高光里出现 |

`Dir`：0 = 横向织纹（垂直排布轴为 U，大腿正面最常见，参考图就是这个），1 = 竖向。要跟着网格 UV 走：模型在大腿外侧有明显 UV 接缝时，优先用横向，接缝不容易被看出来。

### 什么时候不要开

- **皮肤材质**：纹路会被当成脏点或皮肤瑕疵；
- **远景 / 群像场景**：纯程序化不参与 mipmap，高频纹在远处会闪；降到 40 以下或直接关；
- **`MainTex` 本身很花**：贴图已有强烈花纹时，再加织纹只是互相干扰；
- **配合 `Dither=1` + `ZWrite=1`**：抖动会削弱可见纹路，需要把 `StreakStrength` 提高 20% 左右补回来。

### 两个 shader 里的差别

共用同一套拉丝代码，但调制对象不同：

- `StockingsPBR`：纹路同时进入 GGX 镜面和各向异性项，高光带上能看到沿切线方向被切碎的亮暗，最接近照片；
- `StockingsFlat`：只调制 Ambient 主导的漫反射和各向异性项，暗场景里纹路更稳定，不会被阴影贴图吃掉。

## 调参流程建议

1. 先只调 `ThicknessBase` 到「正面对光能看见皮肤、整体发灰」，再用 `MaxOpacity` 收敛轮廓；
2. `Alpha` 是最后的总闸门，想整体更透就往下压，不要靠改 `Density` 反复找平衡；
3. 贴图带镂空（蕾丝）时保持 `TexAlpha = 1`，否则镂空处会变成实心；
4. 加 `BumpMap` 后用 `BumpScale` 把编织纹调到「斜看有光泽、正视不明显」；
5. 各向异性：条纹沿身体竖着走时 `AnisoDir = 1`，横条纹用 0；配合 `AnisoPower` 从 40 起试；
6. 场景偏暗或材质容易发黑就换 `StockingsFlat`，用 `LightInfluence` 和 `AmbientColor` 找平衡；
7. 拉丝放最后：先对齐 `StreakDir` 与 `AnisoDir`，再用 `StreakCut` 定高光里的织纹清晰度，最后用 `StreakStrength` 定整体起伏，`Density` 只按观看距离决定。

## 为什么要有 Flat 版

KK 的角色渲染只有一盏主方向光 + 探针环境光，阴影和背光面会直接把 PBR 材质压到接近黑。黑色蕾丝在背光时几乎看不出花纹。`StockingsFlat` 用贴图色 × Ambient 兜底，方向光只贡献 35%（默认），因此在暗处依然能看到面料细节，也不会因为阴影贴图变脏。

## 双层网格技巧

单层几何做不出「大腿内侧、交叠处更暗」。做法：复制一份袜子网格，沿法线内推 1 mm，内层用同一个 shader 但 `ThicknessBase` 调高、`Color` 调暗。alpha 混合本身会做二次吸收，两层叠出来的过渡比任何单层贴图都自然。

## 皮肤影响（GrabPass）

普通 alpha 混合的结果是 `背景 × (1-α) + 袜子 × α`，透明的部分必然带出**全部真实皮肤颜色**，这一点没法在混合端调整。

所以 shader 里加了 `GrabPass { "_Backdrop" }`：先抓取当前画面的背景，按 `BackdropStrength` 去饱和并压向 `BackdropTint`，再手动与袜子色合成，输出不透明结果。

```hlsl
half3 bg  = tex2D(_Backdrop, screenUV).rgb;
half  lum = dot(bg, half3(0.299, 0.587, 0.114));
half3 toned = lum * _BackdropTint.rgb * 2.0;      // 去色 + 压向目标色调
half  strength = _BackdropStrength * saturate(alpha * 3.0);
half3 bgFinal = lerp(bg, toned, strength);        // 镂空(alpha≈0)保留原始背景
return half4(lerp(bgFinal, col, alpha), 1.0);
```

调法：

- 觉得「皮肤色太抢、袜子本色被冲淡」→ 提高 `BackdropStrength`（0.5 ~ 0.8），皮肤亮度被压平，整体更接近纯色丝袜
- 觉得「透出来的地方发红/发暖」→ 把 `BackdropTint` 调成偏冷的灰蓝，红色会被中和
- 觉得「镂空/破洞处变灰了」→ 降低 `BackdropStrength`，遮罩为 0 的地方会自动保留原始背景

代价：GrabPass 每个使用该材质的物体、每个相机每帧做一次全屏拷贝。一件衣服 1 ~ 2 个材质、单人场景影响很小；同屏大量角色同时穿这套材质时建议把 `BackdropStrength` 调到 0 以下（不启用）或直接换 `StockingsFlat`。

## 贴图 UV

所有贴图（MainTex / BumpMap / NormalMap / OcclusionMap / AlphaMask / AnisoMask / MatCap / MatCapMask）都使用模型 UV0，各自带独立的 `_贴图名_ST`，在像素着色器里单独做 offset/scale 变换。

也就是说**面板上每张贴图的「偏移 X/Y、比例 X/Y」都是有效的**，可以单独平铺或平移法线纹、遮罩，不受主贴图影响。

早期版本 BumpMap 没做 ST 变换、OcclusionMap 误用 UV1，这两处已在 1.2.0 修正。

## 为什么混合状态是硬编码的

`Blend SrcAlpha OneMinusSrcAlpha` 直接写死在 pass 里，没有用 `Blend [_SrcBlend] [_DstBlend]`。

原因：KK 原版服装 shader 本身就有 `_SrcBlend`/`_DstBlend`/`_ZWrite` 这些同名属性。MaterialEditor 切换 shader 时只按 manifest 的 `DefaultValue` 覆盖，不会重置其余属性，材质会保留原版的值（服装多为 `One / Zero / ZWrite=1` 的不透明设置）。那样 alpha 再低也会被直接覆盖成不透明，表现为「该透明的地方一片白」。

同理 `_ZWrite` → `_ZWriteMode`、`_Cull` → `_CullMode` 也改了名，避免吃到原版残留值。`_Color`、`_MainTex`、`_BumpMap`、`_OcclusionMap` 则是有意沿用原属性名，好让你换 shader 时保留原来的颜色和贴图。

## 其他丝袜 shader 的面板对照

参考面板（`亮带与反射` / `颜色与透明度` 两页）的原始读数、与本 shader 的逐项换算、1.7.0 新增 8 项的详解，以及照那张面板调出的黑丝 / 白丝等价配方，都整理在同目录的 **[参考面板对照.md](参考面板对照.md)**。

速记三条换算：

- 粗糙度 ⇄ 平滑度：`Smoothness = 1 - 粗糙度`（亮带粗糙度 0.79 → `Smoothness` 0.21）
- 边缘最大厚度 0~16 是原始吸收系数，对应我们的 `Density` 6 ~ 8
- 「压制材质自发光」不用管：本 shader 不输出 emission

## 已知限制

- 没有 ShadowCaster pass，衣物不投射阴影（贴合身体时通常是优点）。
- 透明物体不写深度，极端角度下仍可能与皮肤/内裤穿插，用 `Dither=1` + `ZWrite=1` 规避。
- 没有天空盒 / 反射探针的镜面反射，环境重建依赖 `AmbientColor` 与 SH。
- `StockingsFlat` 不吃附加光，多光源场景下亮度不随灯数量变化（这是刻意的）。

## 关于法线贴图

shader 用 `UnpackNormal`，在 d3d11 上走 DXT5nm 通道（x 存 A、y 存 G）。Unity Normal Map 导入器会自动打包，直接用 PNG 即可。

只有代码里手工构造 `Texture2D` 时需要注意通道布局，否则法线解歪、整片发黑——`PreviewRender.cs` 里的 `MakeNormalMap()` 就是按这个布局写的。
