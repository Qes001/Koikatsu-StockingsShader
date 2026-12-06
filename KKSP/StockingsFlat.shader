// KKSP/Stockings Flat
// 低光照依赖版本的半透明丝袜/蕾丝着色器 - Koikatsu / Unity 5.6 内置前向管线
//
// 与 StockingsPBR 共用同一套光学模型(厚度 + Beer-Lambert 吸收 -> alpha),
// 区别在于光照: 颜色主要由贴图与 Ambient 决定, 方向光只做轻微调制,
// 也不乘阴影衰减。适合黑色蕾丝、网纱这类在暗场景里容易糊成纯黑的材质。
//
// LightInfluence = 0 -> 完全不受光照(纯贴图色 + Ambient 兜底)
// LightInfluence = 1 -> 接近普通受光, 但仍保留 Ambient 下限

Shader "StockingsFlat"
{
    Properties
    {
        _MainTex ("Albedo (RGB) Alpha (A)", 2D) = "gray" {}
        _Color ("Tint", Color) = (1, 1, 1, 1)
        _TexBrightness ("Texture Brightness", Range(0, 3)) = 1
        _BumpMap ("Normal Map", 2D) = "bump" {}
        _BumpScale ("Normal Scale", Float) = 1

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

        _LightInfluence ("Light Influence", Range(0, 1)) = 0.35
        _AmbientColor ("Ambient / Base Brightness", Color) = (0.55, 0.55, 0.58, 1)
        _Brightness ("Dark Boost (light-independent)", Range(0, 3)) = 0
        _SpecTint ("Specular Tint", Color) = (0.45, 0.45, 0.5, 1)
        _SpecIntensity ("Direct Specular Total", Range(0, 3)) = 1
        _EnvReflection ("Environment Reflection", Range(0, 2)) = 0
        _Anisotropy ("Anisotropy", Range(0, 2)) = 0.4
        _AnisoPower ("Aniso Power", Range(1, 200)) = 40
        _AnisoDir ("Aniso Direction (0=U 1=V)", Range(0, 1)) = 0.2
        _AnisoRotate ("Fiber Rotate (deg)", Range(0, 360)) = 0
        _SheenColor ("Sheen Color", Color) = (0.5, 0.51, 0.58, 1)
        _SheenPower ("Sheen Power", Range(1, 8)) = 3.5
        _SheenStrength ("Sheen Strength", Range(0, 2)) = 0.2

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

        sampler2D _MainTex;
        sampler2D _BumpMap;
        sampler2D _NormalMap;
        sampler2D _AlphaMask;
        sampler2D _AnisoMask;
        sampler2D _MatCap;
        sampler2D _MatCapMask;
        sampler2D _StreakMask;
        float4 _MainTex_ST;
        float4 _BumpMap_ST;
        float4 _NormalMap_ST;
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
        half _AlphaMaskStrength;
        half _AnisoMaskStrength;
        half _MatCapStrength;
        half _MatCapSize;
        half _Alpha;
        half _TexAlpha;
        half _ColorAlpha;
        half _Solidness;
        half _BackdropStrength;
        half4 _BackdropTint;
        half _BackdropBrightness;
        sampler2D _Backdrop;
        half _ThicknessBase;
        half _ThicknessGain;
        half _Density;
        half _GrazingClamp;
        half _OpacityBias;
        half _MaxOpacity;
        half _EdgeDarken;
        half _EdgePower;
        half _TexBrightness;
        half _LightInfluence;
        half _Brightness;
        half _Anisotropy;
        half _AnisoPower;
        half _AnisoDir;
        half _AnisoRotate;
        half _SpecIntensity;
        half _EnvReflection;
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
        half _Dither;
        half _LineWidth;

        struct appdata
        {
            float4 vertex : POSITION;
            float3 normal : NORMAL;
            float4 tangent : TANGENT;
            float2 texcoord : TEXCOORD0;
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
            float4 screenPos : TEXCOORD5;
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
            o.screenPos = ComputeScreenPos(o.pos);
            return o;
        }

        // Kajiya-Kay 各向异性高光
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

        // 背景合成: 按 Skin Influence 压掉皮肤色, 镂空处保留原始背景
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

        half DitherNoise(float2 pos)
        {
            return frac(52.9829189 * frac(dot(pos, float2(0.06711056, 0.00583715))));
        }

        half4 fragBase(v2f i) : SV_Target
        {
            half4 albedoTex = tex2D(_MainTex, i.uv.xy);
            half4 c = albedoTex * _Color;
            c.rgb *= _TexBrightness;

            // 各贴图用原始 UV 加自己的 ST
            float2 uvRaw = i.uv.zw;
            float2 uvBump = uvRaw * _BumpMap_ST.xy + _BumpMap_ST.zw;
            float2 uvNormal = uvRaw * _NormalMap_ST.xy + _NormalMap_ST.zw;
            float2 uvAMask = uvRaw * _AlphaMask_ST.xy + _AlphaMask_ST.zw;
            float2 uvNMask = uvRaw * _AnisoMask_ST.xy + _AnisoMask_ST.zw;
            float2 uvMC = uvRaw * _MatCap_ST.xy + _MatCap_ST.zw;
            float2 uvMCMask = uvRaw * _MatCapMask_ST.xy + _MatCapMask_ST.zw;
            float2 uvStreak = uvRaw * _StreakMask_ST.xy + _StreakMask_ST.zw;

            half3 nBump = UnpackNormal(tex2D(_BumpMap, uvBump));
            nBump.xy *= _BumpScale;
            half3 nDetail = UnpackNormal(tex2D(_NormalMap, uvNormal));
            nDetail.xy *= _NormalMapScale;
            // whiteout blend: 细节法线叠在基础法线之上
            half3 nrm = normalize(half3(nBump.xy + nDetail.xy, nBump.z * nDetail.z));
            half3 N = normalize(i.wT * nrm.x + i.wB * nrm.y + i.wN * nrm.z);
            half3 V = normalize(_WorldSpaceCameraPos - i.wP);
            half3 L = normalize(UnityWorldSpaceLightDir(i.wP));

            half NdotV = saturate(dot(N, V));
            half NdotL = saturate(dot(N, L));

            // ---- 厚度 / 吸收 (与 PBR 版一致) ----
            half cosv = max(NdotV, _GrazingClamp);
            // Edge Falloff Curve = 1 时与旧版一致, 越大暗边越集中在轮廓
            half grazing = saturate(pow(1.0 - cosv, _EdgePower) * _ThicknessGain);
            half thickness = _ThicknessBase + grazing;

            half transmittance = exp(-_Density * thickness);
            half alpha = saturate(1.0 - transmittance + _OpacityBias);
            alpha = min(alpha, _MaxOpacity);
            alpha = lerp(alpha, 1.0, _Solidness);
            half aMask = lerp(1.0, tex2D(_AlphaMask, uvAMask).r, _AlphaMaskStrength);
            alpha = saturate(alpha * _Alpha * aMask * lerp(1.0, albedoTex.a, _TexAlpha) * lerp(1.0, _Color.a, _ColorAlpha));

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

            // ---- 低依赖光照: Ambient 兜底 + 方向光轻微调制 ----
            half3 lightColor = _LightColor0.rgb;
            half3 ambient = _AmbientColor.rgb * albedo;
            half3 direct = albedo * lightColor * saturate(NdotL) * _LightInfluence;

            half3 T = normalize(lerp(i.wT, i.wB, _AnisoDir));
            T = normalize(T - N * dot(N, T)); // 相对扰动后的法线做正交化
            // 纤维旋转: 绕法线转动切线, 0 度时与旧版一致
            half anisoRad = _AnisoRotate * 0.0174532925;
            T = normalize(T * cos(anisoRad) + cross(N, T) * sin(anisoRad));
            half nMask = lerp(1.0, tex2D(_AnisoMask, uvNMask).r, _AnisoMaskStrength);
            half aniso = AnisoSpec(T, V, L, _AnisoPower) * _Anisotropy * nMask * _SpecIntensity;

            // 高光同样被纹路调制: 只有在高光带里才看得见横向织纹
            aniso *= 1.0 + weave * _StreakCut;

            half3 anisoCol = _SpecTint.rgb * aniso * (lightColor * 0.7 + _AmbientColor.rgb * 0.3);

            half sheen = pow(saturate(1.0 - NdotV), _SheenPower) * _SheenStrength
                       * saturate(NdotL * 0.7 + 0.15);
            half3 sheenCol = _SheenColor.rgb * sheen * (lightColor * 0.5 + _AmbientColor.rgb * 0.4)
                           * (1.0 + weave * _StreakCut * 0.5);

            // MatCap: 视图空间法线采样材质球
            half3 vN = mul((float3x3)UNITY_MATRIX_V, N);
            half2 uvMatCap = (vN.xy * 0.5 + 0.5 - 0.5) / max(_MatCapSize, 0.001) + 0.5;
            half mcMask = tex2D(_MatCapMask, uvMCMask).r;
            half3 matCap = tex2D(_MatCap, uvMatCap).rgb * mcMask * _MatCapStrength;

            // ---- 环境反射: 用光照探针的 SH 近似镜面方向的环境色 ----
            half3 envCol = half3(0.0, 0.0, 0.0);
            if (_EnvReflection > 0.001)
            {
                half3 Rf = reflect(-V, N);
                half3 shR = max(ShadeSH9(half4(Rf, 1.0)), half3(0, 0, 0));
                half fres = pow(1.0 - NdotV, 5.0);
                envCol = shR * _EnvReflection * lerp(_SpecTint.rgb * 0.6, half3(1.0, 1.0, 1.0), fres);
            }

            // ---- 暗环境提亮: 与光照无关的补光 ---
            half3 boost = albedo * _Brightness;

            half3 col = ambient + direct + anisoCol + sheenCol + matCap + envCol + boost;

            if (_Dither > 0.5)
            {
                clip(alpha - DitherNoise(i.screenPos.xy / i.screenPos.w * _ScreenParams.xy) * 0.999);
                return half4(col, 1.0);
            }

            return CompositeBackdrop(i, col, alpha);
        }
        ENDCG

        // ---------- 描边 ----------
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

            float4 vertOutline(appdata v) : SV_POSITION
            {
                float3 wN = UnityObjectToWorldNormal(v.normal);
                float4 wpos = mul(unity_ObjectToWorld, v.vertex);
                wpos.xyz += normalize(wN) * _LineWidth;
                return mul(UNITY_MATRIX_VP, float4(wpos.xyz, 1.0));
            }

            half4 fragOutline() : SV_Target
            {
                if (_LineWidth < 0.00001)
                    discard;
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
    }
}
