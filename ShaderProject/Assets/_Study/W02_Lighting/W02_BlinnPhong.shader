// ==========================================================================
//  W02 · Blinn-Phong（漫反射 + 高光 + 环境光）
//
//  现在有三个方向：
//    N : 表面法线         （每个点一个）
//    L : 光照方向         （从表面指向光源）
//    V : 观察方向         （从表面指向相机）
//
//  漫反射（Lambert）
//      N·L 衡量"正对光源的程度"，向四面八方均匀散开
//
//  镜面高光（Blinn-Phong）
//      不用算反射方向，改用 L 和 V 的"中间方向" H = normalize(L + V)
//      N 和 H 越对齐，高光越强。
//      pow(..., _Gloss) 控制高光多集中：Gloss 越大 → 亮斑越小越锐利
//
//  观察方向 V 依赖相机位置 —— 所以移动相机，高光会动，而漫反射不会。
// ==========================================================================

Shader "Study/W02_BlinnPhong"
{
    Properties
    {
        _BaseColor ("基础颜色", Color) = (1, 1, 1, 1)
        _Ambient ("环境光强度", Range(0, 1)) = 0.1
        _Gloss ("高光锐度（越大亮斑越小）", Range(1, 256)) = 32
        _SpecStrength ("高光强度", Range(0, 2)) = 1
        _SpecOnly ("只看高光（调试用）", Range(0, 1)) = 0
        _FresnelColor ("边缘光颜色", Color) = (1, 1, 1, 1)
        _FresnelPower ("边缘光锐度（越大越窄）", Range(1, 8)) = 3
        _FresnelStrength ("边缘光强度", Range(0, 2)) = 1
        _FresnelOnly ("只看边缘光（调试用）", Range(0, 1)) = 0
    }

    SubShader
    {
        Tags
        {
            "RenderType"     = "Opaque"
            "Queue"          = "Geometry"
            "RenderPipeline" = "UniversalPipeline"
        }

        Pass
        {
            Name "BlinnPhong"
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM
            #pragma target 3.0
            #pragma vertex   vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float4 _BaseColor;
                float  _Ambient;
                float  _Gloss;
                float  _SpecStrength;
                float  _SpecOnly;
                float4 _FresnelColor;
                float  _FresnelPower;
                float  _FresnelStrength;
                float  _FresnelOnly;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS   : NORMAL;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 normalWS   : TEXCOORD0;
                float3 positionWS : TEXCOORD1;
            };

            Varyings vert (Attributes v)
            {
                Varyings o;
                o.positionCS = TransformObjectToHClip(v.positionOS.xyz);
                o.normalWS   = TransformObjectToWorldNormal(v.normalOS);
                o.positionWS = TransformObjectToWorld(v.positionOS.xyz);
                return o;
            }

            half4 frag (Varyings i) : SV_Target
            {
                // ---- 三个方向 ----
                float3 N = normalize(i.normalWS);
                Light mainLight = GetMainLight();
                float3 L = normalize(mainLight.direction);              // 指向光源
                float3 V = normalize(GetWorldSpaceViewDir(i.positionWS)); // 指向相机

                // ---- 漫反射（Lambert）----
                float NdotL = saturate(dot(N, L));
                float3 diffuse = _BaseColor.rgb * mainLight.color * NdotL;

                // ---- 高光（Blinn-Phong）----
                float3 H = normalize(L + V);        // 半角向量
                float NdotH = saturate(dot(N, H));
                float specTerm = pow(NdotH, _Gloss) * _SpecStrength;
                float3 specular = mainLight.color * specTerm;

                // ---- 环境光 ----
                float3 ambient = _BaseColor.rgb * _Ambient;

                // ---- Fresnel 边缘光 ----
                // N·V：表面正对相机时 = 1；掠射（球的边缘）时接近 0
                // 1 - N·V 在边缘接近 1，pow 之后只有边缘亮
                float NdotV = saturate(dot(N, V));
                float fresnel = pow(1.0 - NdotV, _FresnelPower) * _FresnelStrength;
                float3 rim = _FresnelColor.rgb * fresnel;

                // 调试：只看某一项，排除其他项干扰
                if (_SpecOnly > 0.5)
                    return half4(specular, 1.0);
                if (_FresnelOnly > 0.5)
                    return half4(rim, 1.0);

                return half4(diffuse + specular + ambient + rim, 1.0);
            }
            ENDHLSL
        }
    }
}
