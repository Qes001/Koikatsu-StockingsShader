// KKSP/Stockings PBR
// 半透明丝袜着色器 - Koikatsu / Unity 5.6 内置前向管线
//
// 光学模型:
//   光程 path = 1 / max(N.V, clamp)  -> 视线越斜, 穿过的纤维越多 -> 越厚
//   透射率 T = exp(-density * thickness)      (Beer-Lambert)
//   不透明度 alpha = 1 - T
//   同时随厚度做二次吸收压暗, 得到"边缘实、正面透、层叠加深"的观感
// 光照: GGX 镜面 + Lambert 漫反射 + 菲涅尔 sheen + SH 环境光

Shader "StockingsPBR"
{
    Properties
    {
        _MainTex ("Albedo (RGB) Alpha (A)", 2D) = "gray" {}
        _Color ("Tint", Color) = (1, 1, 1, 1)
        _TexBrightness ("Texture Brightness", Range(0, 3)) = 1
        // 空白区域剔除: 贴图上没有内容的像素直接丢弃, 露出下面的皮肤, 不受任何光照/颜色/亮度参数影响
        _CutTexAlpha ("Cut Blank: Alpha Below (0=off)", Range(0, 1)) = 0.02
        _CutTexLumaLow ("Cut Blank: Luma Below (0=off)", Range(0, 1)) = 0
        _CutTexLumaHigh ("Cut Blank: Luma Above (1=off)", Range(0, 1)) = 1
        _BumpMap ("Bump (Normal)", 2D) = "bump" {}
        _BumpScale ("Bump Scale", Float) = 1
        _NormalMap ("Normal Map (Detail)", 2D) = "bump" {}
        _NormalMapScale ("Normal Map Scale", Float) = 1
        _OcclusionMap ("Occlusion", 2D) = "white" {}
        _OcclusionStrength ("Occlusion Strength", Range(0, 1)) = 1

        _AlphaMask ("Alpha Mask (R)", 2D) = "white" {}
        _AlphaMaskStrength ("Alpha Mask Strength", Range(0, 1)) = 1
        _AnisoMask ("Anisotropy Mask (R)", 2D) = "white" {}
        _AnisoMaskStrength ("Aniso Mask Strength", Range(0, 1)) = 1
        _MatCap ("MatCap", 2D) = "white" {}
        _MatCapMask ("MatCap Mask (R)", 2D) = "white" {}
        _MatCapStrength ("MatCap Strength", Range(0, 2)) = 0
        _MatCapSize ("MatCap Size", Range(0.1, 4)) = 1

        _Alpha ("Opacity", Range(0, 1)) = 0.9
        _BackdropStrength ("Skin Influence", Range(0, 1)) = 0.35
        _BackdropTint ("Skin Tone Replace", Color) = (0.5, 0.5, 0.55, 1)
        _BackdropBrightness ("Skin Backdrop Brightness", Range(0, 2)) = 1
        _TexAlpha ("Use Texture Alpha", Range(0, 1)) = 1
        _ColorAlpha ("Use Color Alpha", Range(0, 1)) = 1
        _Solidness ("Solidness", Range(0, 1)) = 0.35

        _ThicknessBase ("Thickness (facing)", Range(0, 1)) = 0.35
        _ThicknessGain ("Thickness (grazing gain)", Range(0, 4)) = 0.8
        _Density ("Absorption Density", Range(0, 10)) = 2.6
        _GrazingClamp ("Grazing Clamp", Range(0.02, 1)) = 0.12
        _OpacityBias ("Extra Opacity", Range(0, 1)) = 0.05
        _MaxOpacity ("Max Opacity", Range(0, 1)) = 0.95
        _EdgeDarken ("Edge Darkening", Range(0, 1)) = 0.4
        _EdgePower ("Edge Falloff Curve", Range(0.3, 6)) = 1

        _Smoothness ("Smoothness (broad)", Range(0, 1)) = 0.62
        _SharpSmoothness ("Smoothness (sharp)", Range(0, 1)) = 0.5
        _SharpRatio ("Sharp Highlight Ratio", Range(0, 1)) = 0
        _SpecIntensity ("Direct Specular Total", Range(0, 3)) = 1
        _DiffuseIntensity ("Diffuse Light Total", Range(0, 2)) = 1
        _Metallic ("Metallic", Range(0, 1)) = 0
        _SpecTint ("Specular Tint", Color) = (0.45, 0.45, 0.5, 1)
        _Reflectivity ("Reflection Base (F0)", Range(0, 0.2)) = 0.035
        _EnvReflection ("Environment Reflection", Range(0, 2)) = 0
        _Anisotropy ("Anisotropy", Range(0, 2)) = 0.4
        _AnisoPower ("Aniso Power", Range(1, 200)) = 40
        _AnisoDir ("Aniso Direction (0=U 1=V)", Range(0, 1)) = 0.2
        _AnisoRotate ("Fiber Rotate (deg)", Range(0, 360)) = 0
        _SheenColor ("Sheen Color", Color) = (0.5, 0.51, 0.58, 1)
        _SheenPower ("Sheen Power", Range(1, 8)) = 3.5
        _SheenStrength ("Sheen Strength", Range(0, 2)) = 0.2
        _AmbientColor ("Ambient Color", Color) = (0.06, 0.065, 0.085, 1)
        _AmbientBoost ("SH Boost", Range(0, 3)) = 1
        _Brightness ("Dark Boost (light-independent)", Range(0, 3)) = 0
        _ShadowStrength ("Shadow Strength", Range(0, 1)) = 1

        _StreakEnable ("Streak Enable", Range(0, 1)) = 0
        _StreakMask ("Streak Mask (R)", 2D) = "white" {}
        _StreakMaskStrength ("Streak Mask Strength", Range(0, 1)) = 1
        _StreakDir ("Streak Direction (0=U 1=V)", Range(0, 1)) = 0
        _StreakDensity ("Streak Density", Range(0, 240)) = 56
        _StreakSoftness ("Streak Softness (0=line 1=sine)", Range(0, 1)) = 1
        _StreakWidth ("Streak Width (hard line)", Range(0.02, 1)) = 0.35
        _StreakLength ("Streak Segment Length", Range(0.02, 4)) = 0.5
        _StreakVariation ("Streak Variation", Range(0, 1)) = 0.1
        _StreakStrength ("Streak Grain (diffuse)", Range(0, 1)) = 0.18
        _StreakCut ("Streak Grain (specular)", Range(0, 1)) = 0.5

        _Dither ("Dither (needs ZWrite=1)", Range(0, 1)) = 0
        [Enum(Off, 0, Front, 1, Back, 2)] _CullMode ("Cull", Float) = 2
        _ZWriteMode ("ZWrite", Range(0, 1)) = 0

        _LineColor ("Outline Color", Color) = (0.015, 0.015, 0.02, 1)
        _LineWidth ("Outline Width", Range(0, 0.2)) = 0
    }

    SubShader
    {
        Tags
        {
            "Queue" = "Transparent"
            "RenderType" = "Transparent"
            "IgnoreProjector" = "True"
        }
        LOD 300

        GrabPass { "_Backdrop" }

        CGINCLUDE
        #include "UnityCG.cginc"
        #include "UnityLightingCommon.cginc"
        #include "AutoLight.cginc"

        #define SOCK_PI 3.14159265359

        sampler2D _MainTex;
        sampler2D _BumpMap;
        sampler2D _NormalMap;
        sampler2D _OcclusionMap;
        sampler2D _AlphaMask;
        sampler2D _AnisoMask;
        sampler2D _MatCap;
        sampler2D _MatCapMask;
        sampler2D _StreakMask;
        float4 _MainTex_ST;
        float4 _BumpMap_ST;
        float4 _NormalMap_ST;
        float4 _OcclusionMap_ST;
        float4 _AlphaMask_ST;
        float4 _AnisoMask_ST;
        float4 _MatCap_ST;
        float4 _MatCapMask_ST;
        float4 _StreakMask_ST;

        half4 _Color;
        half4 _SpecTint;
        half4 _SheenColor;
        half4 _AmbientColor;
        half4 _LineColor;
        half _BumpScale;
        half _NormalMapScale;
        half _OcclusionStrength;
        half _AlphaMaskStrength;
        half _AnisoMaskStrength;
        half _MatCapStrength;
        half _MatCapSize;
        half _ThicknessBase;
        half _ThicknessGain;
        half _Density;
        half _GrazingClamp;
        half _OpacityBias;
        half _MaxOpacity;
        half _EdgeDarken;
        half _EdgePower;
        half _TexBrightness;
        half _CutTexAlpha;
        half _CutTexLumaLow;
        half _CutTexLumaHigh;
        half _Alpha;
        half _TexAlpha;
        half _ColorAlpha;
        half _Solidness;
        half _BackdropStrength;
        half4 _BackdropTint;
        half _BackdropBrightness;
        sampler2D _Backdrop;
        half _Smoothness;
        half _SharpSmoothness;
        half _SharpRatio;
        half _SpecIntensity;
        half _DiffuseIntensity;
        half _Metallic;
        half _Reflectivity;
        half _EnvReflection;
        half _Anisotropy;
        half _AnisoPower;
        half _AnisoDir;
        half _AnisoRotate;
        half _StreakEnable;
        half _StreakStrength;
        half _StreakCut;
        half _StreakDensity;
        half _StreakSoftness;
        half _StreakWidth;
        half _StreakLength;
        half _StreakVariation;
        half _StreakDir;
        half _StreakMaskStrength;
        half _SheenPower;
        half _SheenStrength;
        half _AmbientBoost;
        half _Brightness;
        half _ShadowStrength;
        half _Dither;
        half _LineWidth;

        struct appdata
        {
            float4 vertex : POSITION;
            float3 normal : NORMAL;
            float4 tangent : TANGENT;
            float2 texcoord : TEXCOORD0;
            float2 texcoord1 : TEXCOORD1;
            half4 color : COLOR;
        };

        struct v2f
        {
            float4 pos : SV_POSITION;
            float4 uv : TEXCOORD0;
            float3 wN : TEXCOORD1;
            float3 wT : TEXCOORD2;
            float3 wB : TEXCOORD3;
            float3 wP : TEXCOORD4;
            half4 color : TEXCOORD5;
            float4 screenPos : TEXCOORD6;
            UNITY_SHADOW_COORDS(7)
        };

        v2f vert(appdata v)
        {
            v2f o;
            UNITY_INITIALIZE_OUTPUT(v2f, o);
            o.pos = UnityObjectToClipPos(v.vertex);
            o.uv = float4(TRANSFORM_TEX(v.texcoord, _MainTex), v.texcoord);
            o.wN = UnityObjectToWorldNormal(v.normal);
            o.wT = UnityObjectToWorldDir(v.tangent.xyz);
            o.wB = cross(o.wN, o.wT) * (v.tangent.w * unity_WorldTransformParams.w);
            o.wP = mul(unity_ObjectToWorld, v.vertex).xyz;
            o.color = v.color;
            o.screenPos = ComputeScreenPos(o.pos);
            TRANSFER_SHADOW(o);
            return o;
        }

        // GGX / Smith-Schlick 镜面, 已包含 N.L
        half3 SpecularGGX(half3 N, half3 V, half3 L, half3 F0, half roughness)
        {
            half3 H = normalize(L + V);
            half NdotL = saturate(dot(N, L));
            half NdotV = saturate(dot(N, V));
            half NdotH = saturate(dot(N, H));
            half VdotH = saturate(dot(V, H));

            half a = max(roughness * roughness, 1e-4);
            half d = NdotH * NdotH * (a - 1.0) + 1.0;
            half D = a / (SOCK_PI * d * d);

            half k = roughness * 0.5;
            half G = (NdotV / (NdotV * (1.0 - k) + k)) * (NdotL / (NdotL * (1.0 - k) + k));

            half3 F = F0 + (1.0 - F0) * pow(1.0 - VdotH, 5.0);

            return (D * G) * F / max(4.0 * NdotV * NdotL, 0.001) * NdotL;
        }

        // Kajiya-Kay 各向异性高光: 沿切线方向的纤维产生横向拉伸的高光
        half AnisoSpec(half3 T, half3 V, half3 L, half power)
        {
            half3 H = normalize(L + V);
            half TdotH = dot(T, H);
            half sinTH = sqrt(max(0.0, 1.0 - TdotH * TdotH));
            return pow(sinTH, power);
        }

        // 无贴图哈希, 给每条丝不同的宽度/断口
        float Hash11(float n)
        {
            return frac(sin(n * 127.1) * 43758.5453);
        }

        // 程序化拉丝: 沿 _StreakDir 选定的排布轴做周期性明暗纹路
        // 返回 0..1, 0.5 = 平均值(不改变明暗), 越大越亮
        // Softness=1 是平滑的正弦纹(织物磨砂感), =0 是窄峰硬线(白丝的高光丝)
        half StreakPattern(float2 uvRaw)
        {
            // p.x = 垂直于丝的排布轴, p.y = 沿丝方向
            float2 p = lerp(uvRaw.yx, uvRaw, _StreakDir);

            // 横向周期: Density 决定条的条数
            float cell = p.x * _StreakDensity;

            // 硬线: 三角波取窄峰
            half tri = 1.0 - abs(frac(cell) * 2.0 - 1.0);
            half hard = smoothstep(1.0 - max(_StreakWidth, 0.001), 1.0, tri);

            // 柔性: 正弦, 得到连续的明暗起伏, 不会出现硬边和阶梯
            half soft = 0.5 + 0.5 * sin(cell * 6.2831853);

            half band = lerp(hard, soft, saturate(_StreakSoftness));

            // 每条丝一个固定随机值: 决定断口位置与强度差异
            half rnd = Hash11(floor(cell) * 7.31 + 1.7);

            // 沿丝方向按 Length 分段随机, 制造长短不一的断口
            half seg = Hash11(floor(p.y / max(_StreakLength, 0.001)) * 13.7 + rnd * 47.0);
            half keep = smoothstep(rnd * 0.6, rnd * 0.6 + 0.30, seg);
            keep = lerp(1.0, keep, saturate(_StreakVariation));

            // 断口处回落到平均值而不是全黑, 这样织物整体明暗不会被撕开
            band = lerp(0.5, band, keep);

            // 每根丝的强弱差异
            band = 0.5 + (band - 0.5) * lerp(1.0, rnd, _StreakVariation * 0.5);

            return band;
        }

        // 把 GrabPass 抓到的背景按 Skin Influence 处理后再与袜子色合成
        // alpha 越低(越透)背景参与越多, 镂空处保留原始背景
        half4 CompositeBackdrop(v2f i, half3 col, half alpha)
        {
            float2 suv = i.screenPos.xy / i.screenPos.w;
            half3 bg = tex2D(_Backdrop, suv).rgb;
            half lum = dot(bg, half3(0.299, 0.587, 0.114));

            // tint 以 0.5 为中性: 先把色相归一化再加亮度, 避免 tint 调成白色时把皮肤乘成纯白
            half3 tintHue = max(_BackdropTint.rgb, half3(0.0, 0.0, 0.0)) * 2.0;
            half tintLum = max(dot(tintHue, half3(0.299, 0.587, 0.114)), 0.001);
            half3 toned = lum * (tintHue / tintLum) * max(_BackdropBrightness, 0.0);

            half strength = _BackdropStrength * saturate(alpha * 3.0);
            half3 bgFinal = saturate(lerp(bg, toned, strength));
            return half4(lerp(bgFinal, col, alpha), 1.0);
        }

        // 4x4 交错梯度噪声, 用于抖动透明
        half DitherNoise(float2 pos)
        {
            return frac(52.9829189 * frac(dot(pos, float2(0.06711056, 0.00583715))));
        }

        // 空白区域判定: 贴图上没有内容的像素 (alpha 太低 / 亮度太低 = 黑底空白 / 亮度太高 = 白底空白)
        // 直接丢弃像素, 该处等同于「没有这部分建模」: 完全透出下面的皮肤/背景,
        // 也不再参与任何光照、颜色、亮度、描边参数
        void ClipBlankTexel(half4 texel)
        {
            half luma = dot(texel.rgb, half3(0.299, 0.587, 0.114));
            // 三个判据取最小值: 任一低于 0 即丢弃; 阈值设为关闭值时该项恒 >= 0
            clip(min(min(texel.a - _CutTexAlpha, luma - _CutTexLumaLow), _CutTexLumaHigh - luma));
        }

        void ComputeSocks(v2f i, half3 L, half3 lightColor, half atten, out half3 outColor, out half alpha)
        {
            half4 albedoTex = tex2D(_MainTex, i.uv.xy);
            // 空白区域在最前面剔除, 后面的光照/颜色/亮度参数对它没有任何作用
            ClipBlankTexel(albedoTex);
            half4 c = albedoTex * _Color;
            c.rgb *= _TexBrightness;

            // 各贴图用原始 UV 加自己的 ST, 面板上的偏移/比例才会生效
            float2 uvRaw = i.uv.zw;
            float2 uvBump = uvRaw * _BumpMap_ST.xy + _BumpMap_ST.zw;
            float2 uvNormal = uvRaw * _NormalMap_ST.xy + _NormalMap_ST.zw;
            float2 uvOcc = uvRaw * _OcclusionMap_ST.xy + _OcclusionMap_ST.zw;
            float2 uvAMask = uvRaw * _AlphaMask_ST.xy + _AlphaMask_ST.zw;
            float2 uvNMask = uvRaw * _AnisoMask_ST.xy + _AnisoMask_ST.zw;
            float2 uvMC = uvRaw * _MatCap_ST.xy + _MatCap_ST.zw;
            float2 uvMCMask = uvRaw * _MatCapMask_ST.xy + _MatCapMask_ST.zw;
            float2 uvStreak = uvRaw * _StreakMask_ST.xy + _StreakMask_ST.zw;

            half occ = lerp(1.0, tex2D(_OcclusionMap, uvOcc).r, _OcclusionStrength);

            half3 nBump = UnpackNormal(tex2D(_BumpMap, uvBump));
            nBump.xy *= _BumpScale;
            half3 nDetail = UnpackNormal(tex2D(_NormalMap, uvNormal));
            nDetail.xy *= _NormalMapScale;
            // whiteout blend: 细节法线叠在基础法线之上
            half3 nrm = normalize(half3(nBump.xy + nDetail.xy, nBump.z * nDetail.z));
            half3 N = normalize(i.wT * nrm.x + i.wB * nrm.y + i.wN * nrm.z);
            half3 V = normalize(_WorldSpaceCameraPos - i.wP);

            half NdotV = saturate(dot(N, V));
            half NdotL = saturate(dot(N, L));

            // ---- 厚度 / 吸收 ----
            half cosv = max(NdotV, _GrazingClamp);
            // Edge Falloff Curve = 1 时与旧版一致, 越大暗边越集中在轮廓
            half grazing = saturate(pow(1.0 - cosv, _EdgePower) * _ThicknessGain);
            half thickness = _ThicknessBase + grazing;

            half transmittance = exp(-_Density * thickness);
            alpha = saturate(1.0 - transmittance + _OpacityBias);
            alpha = min(alpha, _MaxOpacity);
            // 先按 Solidness 把厚度算出的 alpha 拉实, 再乘各处遮罩, 镂空仍然可到 0
            alpha = lerp(alpha, 1.0, _Solidness);
            half aMask = lerp(1.0, tex2D(_AlphaMask, uvAMask).r, _AlphaMaskStrength);
            alpha = saturate(alpha * _Alpha * aMask
                             * lerp(1.0, albedoTex.a, _TexAlpha)
                             * lerp(1.0, _Color.a, _ColorAlpha));

            // 厚的地方二次吸收, 颜色更实更深
            half3 albedo = c.rgb * lerp(1.0, 1.0 - _EdgeDarken, grazing);

            // ---- 拉丝纹路: -1..1 的双向明暗起伏, 0 = 无纹路 ----
            half weave = 0.0;
            if (_StreakEnable > 0.5 && (_StreakStrength > 0.001 || _StreakCut > 0.001))
            {
                half sMask = lerp(1.0, tex2D(_StreakMask, uvStreak).r, _StreakMaskStrength);
                // 遮罩只衰减纹路幅度, 不把纹路整体压黑
                half band = 0.5 + (StreakPattern(uvRaw) - 0.5) * sMask;
                weave = band * 2.0 - 1.0;
            }

            // 漫反射: 纱线粗细造成的明暗起伏
            albedo *= 1.0 + weave * _StreakStrength;
            half3 diffuse = albedo * (1.0 - _Metallic);

            // ---- 镜面 ----
            half roughness = max(1.0 - _Smoothness, 0.08);
            half3 F0 = lerp(half3(_Reflectivity, _Reflectivity, _Reflectivity), albedo, _Metallic) * _SpecTint.rgb;
            half3 spec = SpecularGGX(N, V, L, F0, roughness);
            // 细高光: 第二层更窄的 GGX, 用占比与宽高光混合
            if (_SharpRatio > 0.001)
            {
                half sharpRoughness = max(1.0 - _SharpSmoothness, 0.04);
                half3 specSharp = SpecularGGX(N, V, L, F0, sharpRoughness);
                spec = lerp(spec, specSharp, _SharpRatio);
            }
            spec *= _SpecIntensity;

            // ---- 各向异性: 编织纤维的横向光泽 ----
            half3 T = normalize(lerp(i.wT, i.wB, _AnisoDir));
            T = normalize(T - N * dot(N, T)); // 相对扰动后的法线做正交化
            // 纤维旋转: 绕法线转动切线, 0 度时与旧版一致
            half anisoRad = _AnisoRotate * 0.0174532925;
            T = normalize(T * cos(anisoRad) + cross(N, T) * sin(anisoRad));
            half nMask = lerp(1.0, tex2D(_AnisoMask, uvNMask).r, _AnisoMaskStrength);
            half aniso = AnisoSpec(T, V, L, _AnisoPower) * _Anisotropy * nMask;

            // 高光同样被纹路调制: 只有在高光带里才看得见横向织纹
            spec *= 1.0 + weave * _StreakCut;
            aniso *= 1.0 + weave * _StreakCut;

            spec += _SpecTint.rgb * aniso * NdotL;

            half3 direct = (diffuse * NdotL * _DiffuseIntensity + spec) * lightColor * atten;

            // ---- 尼龙 sheen: 掠射角的纤维亮边 ----
            half sheen = pow(saturate(1.0 - NdotV), _SheenPower) * _SheenStrength
                       * saturate(NdotL * 0.7 + 0.15);
            half3 sheenCol = _SheenColor.rgb * sheen * lightColor * atten
                           * (1.0 + weave * _StreakCut * 0.5);

            // ---- 环境光 ----
            half3 sh = max(ShadeSH9(half4(N, 1.0)), half3(0, 0, 0));
            half3 ambient = (_AmbientColor.rgb + sh * _AmbientBoost) * albedo * occ;

            // ---- 环境反射: 用光照探针的 SH 近似镜面方向的环境色 ----
            half3 envCol = half3(0.0, 0.0, 0.0);
            if (_EnvReflection > 0.001)
            {
                half3 Rf = reflect(-V, N);
                half3 shR = max(ShadeSH9(half4(Rf, 1.0)), half3(0, 0, 0));
                half fres = pow(1.0 - NdotV, 5.0);
                envCol = shR * _EnvReflection * lerp(F0 * 2.0, half3(1.0, 1.0, 1.0), fres) * occ;
            }

            // ---- MatCap: 用视图空间法线采样材质球 ----
            half3 vN = mul((float3x3)UNITY_MATRIX_V, N);
            half2 uvMatCap = (vN.xy * 0.5 + 0.5 - 0.5) / max(_MatCapSize, 0.001) + 0.5;
            half mcMask = tex2D(_MatCapMask, uvMCMask).r;
            half3 matCap = tex2D(_MatCap, uvMatCap).rgb * mcMask * _MatCapStrength;

            // ---- 暗环境提亮: 与光照无关的补光, 暗处也能看清面料 ---
            half3 boost = albedo * _Brightness * occ;

            outColor = ambient + direct + sheenCol + matCap + envCol + boost;
        }

        half4 fragBase(v2f i) : SV_Target
        {
            half3 L = normalize(UnityWorldSpaceLightDir(i.wP));
            UNITY_LIGHT_ATTENUATION(atten, i, i.wP);
            // Shadow Strength: 0 = 完全忽略阴影, 1 = 正常受影
            atten = lerp(1.0, atten, saturate(_ShadowStrength));

            half3 col;
            half a;
            ComputeSocks(i, L, _LightColor0.rgb, atten, col, a);

            if (_Dither > 0.5)
            {
                clip(a - DitherNoise(i.screenPos.xy / i.screenPos.w * _ScreenParams.xy) * 0.999);
                return half4(col, 1.0);
            }

            return CompositeBackdrop(i, col, a);
        }

        half4 fragAdd(v2f i) : SV_Target
        {
            half3 L = normalize(UnityWorldSpaceLightDir(i.wP));
            UNITY_LIGHT_ATTENUATION(atten, i, i.wP);
            // Shadow Strength: 0 = 完全忽略阴影, 1 = 正常受影
            atten = lerp(1.0, atten, saturate(_ShadowStrength));

            half3 col;
            half a;
            ComputeSocks(i, L, _LightColor0.rgb, atten, col, a);

            if (_Dither > 0.5)
                clip(a - DitherNoise(i.screenPos.xy / i.screenPos.w * _ScreenParams.xy) * 0.999);

            return half4(col, 0);
        }
        ENDCG

        // ---------- 描边 / Outline ----------
        Pass
        {
            Name "OUTLINE"
            Tags { "LightMode" = "Always" }
            Cull Front
            ZWrite On
            ZTest LEqual
            Blend SrcAlpha OneMinusSrcAlpha

            CGPROGRAM
            #pragma vertex vertOutline
            #pragma fragment fragOutline
            #pragma target 3.0

            struct v2fOutline
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
            };

            v2fOutline vertOutline(appdata v)
            {
                v2fOutline o;
                float3 wN = UnityObjectToWorldNormal(v.normal);
                float4 wpos = mul(unity_ObjectToWorld, v.vertex);
                wpos.xyz += normalize(wN) * _LineWidth;
                o.pos = mul(UNITY_MATRIX_VP, float4(wpos.xyz, 1.0));
                o.uv = TRANSFORM_TEX(v.texcoord, _MainTex);
                return o;
            }

            half4 fragOutline(v2fOutline i) : SV_Target
            {
                if (_LineWidth < 0.00001)
                    discard;
                // 空白区域同样不出描边, 否则镂空处会留一圈线框
                ClipBlankTexel(tex2D(_MainTex, i.uv));
                return _LineColor;
            }
            ENDCG
        }

        // ---------- 主光 ----------
        Pass
        {
            Name "FORWARD"
            Tags { "LightMode" = "ForwardBase" }
            ZWrite [_ZWriteMode]
            Blend SrcAlpha OneMinusSrcAlpha
            Cull [_CullMode]

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragBase
            #pragma target 3.0
            #pragma multi_compile_fwdbase
            ENDCG
        }

        // ---------- 附加光 ----------
        Pass
        {
            Name "FORWARD_ADD"
            Tags { "LightMode" = "ForwardAdd" }
            ZWrite Off
            ZTest LEqual
            Blend One One
            Cull [_CullMode]

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragAdd
            #pragma target 3.0
            #pragma multi_compile_fwdadd_fullshadows
            ENDCG
        }
    }
}
