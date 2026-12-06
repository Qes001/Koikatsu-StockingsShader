# Koikatsu Stockings Shader

半透明丝袜 / 蕾丝着色器，用于 Koikatsu 与 Koikatsu Sunshine 的 MaterialEditor。
两个 shader 共用同一套光学模型（光程推不透明度 + Beer-Lambert 吸收），只有光照处理不同：

| Shader | 用途 |
|---|---|
| `StockingsPBR` | 完整 PBR（GGX + 各向异性 + sheen + SH 环境光），正常打光时质感最好 |
| `StockingsFlat` | 低光照依赖，颜色由贴图与 Ambient 决定，暗场景里的黑色蕾丝不会糊成一团 |

## 目录

```
KKSP/       Koikatsu 版（Unity 5.6.2f1 打包）
  README.md           完整文档：原理 / 参数 / 推荐值 / 已知限制
  参考面板对照.md     其他丝袜 shader 面板的读数、换算与等价配方
  UnityProject/       打包工程
  zipmod/             manifest.xml + abdata/chara
KKSP_KKS/   Koikatsu Sunshine 版（Unity 2019.4.9f1 打包）
  UnityProject/
  zipmod/
```

两个工程的 shader 源码内容完全一致，只是打包用的 Unity 版本不同。改完 shader 记得同步到另一侧再各自打包。

详细说明见 [KKSP/README.md](KKSP/README.md)，包含：

- 光学模型与参数含义（透明度 / 着色 / 拉丝 / 渲染 / 描边）
- 黑丝、白丝、拉丝的推荐参数
- GrabPass 皮肤压制（Skin Influence）的原理与调法
- 双层网格技巧、已知限制、MaterialEditor 加载机制

## 安装

从 Releases 下载对应的 zipmod：

- Koikatsu → `KKSP_StockingsPBR.zipmod`
- Koikatsu Sunshine → `KKSP_StockingsPBR_KKS.zipmod`

放进游戏的 `mods` 目录后重启，材质编辑器的 Shader 下拉里会出现 `StockingsPBR` 与 `StockingsFlat`。

## 版本

`1.10.0` — `StockingsPBR` 新增空白区域剔除（`CutTexAlpha` / `CutTexLumaLow` / `CutTexLumaHigh`）：贴图上没有内容的像素直接丢弃，露出下面的皮肤，且不受任何光照与颜色参数影响；描边也不会出现在空白处。

`1.9.0` — `BackdropTint` 改为归一化（白色 tint 不再把透出的皮肤乘成纯白），新增 `BackdropBrightness`（透出皮肤亮度）与 `DiffuseIntensity`（漫反射总量，压 KK 主光过曝）。

`1.8.0` — 新增 `Brightness`（暗环境提亮，与光照无关的补光）与 `ShadowStrength`（阴影强度，0 = 忽略阴影）；修正 `Solidness` 内置默认值 0.9 → 0.35，解决无贴图材质显示成不透明白的问题。

`1.7.0` — 补齐常见丝袜 shader 面板缺的参数：`SharpSmoothness` / `SharpRatio`（双套高光）、`SpecIntensity`、`Reflectivity`（F0）、`EnvReflection`（SH 环境反射，掠射菲涅尔增强）、`AnisoRotate`（纤维旋转角度）、`EdgePower`（暗边过渡曲线）、`TexBrightness`（贴图颜色亮度）。

`1.6.0` — 拉丝改为双向明暗纹路（`StreakEnable` / `StreakDensity` / `StreakSoftness` / `StreakStrength` / `StreakCut` 等），高光带里呈现横向织纹，不再叠加白色亮线。
