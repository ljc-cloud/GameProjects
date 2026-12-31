// ==========================================================================
//  W03 · 法线贴图可视化
//
//  目标：把"法线贴图里的方向"转换成"世界空间法线"，然后当颜色画出来。
//
//  为什么不能直接把贴图里的方向当世界法线用：
//      贴图存的是【切线空间】的方向 —— 相对表面自己的坐标系：
//          T = 沿 U 方向
//          B = 沿 V 方向
//          N = 表面朝外的方向
//      物体旋转、表面朝向不同，这三个轴在世界里指向就不同，
//      所以必须先经过 T/B/N 这组坐标轴转换到世界空间。
//
//  三行核心：
//      half3 nTS = UnpackNormal( 采样结果 );
//      half3 N = normalize(nTS.x * T + nTS.y * B + nTS.z * Ngeom);
//
//  T / B 从模型顶点数据里的 TANGENT 来（Unity 的网格自带）。
//  UnpackNormal 负责把贴图里 0~1 的颜色还原成 -1~1 的方向；
//  它还要处理 Unity 对法线贴图的特殊压缩（DXT5nm）—— 所以务必把贴图的
//  Texture Type 设成 Normal map。
//
//  _UseMap = 0 时忽略法线贴图，只看原始几何法线，方便对比。
// ==========================================================================

Shader "Study/W03_NormalMapVisual"
{
    Properties
    {
        _NormalMap ("法线贴图", 2D) = "bump" {}
        _UseMap ("0 = 只用几何法线 / 1 = 用法线贴图", Range(0, 1)) = 1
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
            Name "NormalMapVisual"
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM
            #pragma target 3.0
            #pragma vertex   vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            TEXTURE2D(_NormalMap);
            SAMPLER(sampler_NormalMap);

            CBUFFER_START(UnityPerMaterial)
                float4 _NormalMap_ST;
                float  _UseMap;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS   : NORMAL;
                float4 tangentOS  : TANGENT;   // xyz = 切线，w = 副切线的手性
                float2 uv         : TEXCOORD0;
            };

            struct Varyings
            {
                float4 positionCS  : SV_POSITION;
                float3 normalWS    : TEXCOORD0;
                float3 tangentWS   : TEXCOORD1;
                float3 bitangentWS : TEXCOORD2;
                float2 uv          : TEXCOORD3;
            };

            Varyings vert (Attributes v)
            {
                Varyings o;
                o.positionCS = TransformObjectToHClip(v.positionOS.xyz);

                // 几何法线、切线 → 世界空间
                o.normalWS  = TransformObjectToWorldNormal(v.normalOS);
                o.tangentWS = TransformObjectToWorldDir(v.tangentOS.xyz);

                // 副切线 = 法线 × 切线（叉积得到垂直于两者的方向）
                // tangentOS.w 表示手性（+1/-1），unity_WorldTransformParams.w 处理负缩放
                o.bitangentWS = cross(o.normalWS, o.tangentWS) * v.tangentOS.w * unity_WorldTransformParams.w;

                o.uv = TRANSFORM_TEX(v.uv, _NormalMap);
                return o;
            }

            half4 frag (Varyings i) : SV_Target
            {
                float3 Ngeom = normalize(i.normalWS);

                // 从贴图还原切线空间法线（0~1 → -1~1，并处理压缩格式）
                half4 packed = SAMPLE_TEXTURE2D(_NormalMap, sampler_NormalMap, i.uv);
                float3 nTS = UnpackNormal(packed);

                float3 T = normalize(i.tangentWS);
                float3 B = normalize(i.bitangentWS);

                // 切线空间 → 世界空间：用 T/B/N 三个轴当基底组合起来
                float3 Nmap = normalize(nTS.x * T + nTS.y * B + nTS.z * Ngeom);

                float3 N = normalize(lerp(Ngeom, Nmap, _UseMap));

                // 法线当颜色
                return half4(N * 0.5 + 0.5, 1.0);
            }
            ENDHLSL
        }
    }
}
