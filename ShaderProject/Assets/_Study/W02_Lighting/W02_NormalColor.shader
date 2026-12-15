// ==========================================================================
//  W02 · 法线可视化
//
//  输入：每个顶点的法线（Unity 的模型自带的"朝外方向"）
//  输出：把这个方向当颜色画出来
//
//  颜色 ↔ 方向的对应（因为没做任何计算，只是搬过去）：
//    红 = x 方向（左右）
//    绿 = y 方向（上下）
//    蓝 = z 方向（前后）
//
//  注意：颜色范围只能是 0~1，而方向范围是 -1~1，
//        所以要 * 0.5 + 0.5 压一下（和 W1 里把坐标变成颜色是一样的做法）
// ==========================================================================

Shader "Study/W02_NormalColor"
{
    Properties
    {
        // 0 = 模型空间法线（球转起来颜色不变）
        // 1 = 世界空间法线（球转起来颜色会变）
        _Mode ("0 = 模型法线 / 1 = 世界法线", Range(0, 1)) = 1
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
            Name "NormalColor"
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM
            #pragma target 3.0
            #pragma vertex   vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float _Mode;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS   : NORMAL;   // ← 模型自带的法线，不用我们算
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 normalOS   : TEXCOORD0;
                float3 normalWS   : TEXCOORD1;
            };

            Varyings vert (Attributes v)
            {
                Varyings o;
                o.positionCS = TransformObjectToHClip(v.positionOS.xyz);

                o.normalOS = v.normalOS;
                // 把法线也转到世界空间（用专门的函数，不能直接乘模型矩阵）
                o.normalWS = TransformObjectToWorldNormal(v.normalOS);

                return o;
            }

            half4 frag (Varyings i) : SV_Target
            {
                float3 n = lerp(i.normalOS, i.normalWS, _Mode);
                n = normalize(n);            // 保证长度是 1，否则颜色会偏

                // 方向范围 -1~1 → 颜色范围 0~1
                return half4(n * 0.5 + 0.5, 1.0);
            }
            ENDHLSL
        }
    }
}
