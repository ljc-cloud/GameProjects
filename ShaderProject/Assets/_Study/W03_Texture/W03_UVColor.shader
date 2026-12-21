// ==========================================================================
//  W03 · UV 坐标可视化
//
//  每个顶点自带一个二维坐标 UV：
//      u = 0 ~ 1  左右
//      v = 0 ~ 1  上下
//  它表示"这个点对应纹理图片上的哪个位置"。
//
//  这个 shader 还不采样任何图片，只是把 UV 当颜色画出来：
//      红 = u（左右）
//      绿 = v（上下）
//
//  看到的渐变就是模型的 UV 展开图 —— 也就是纹理在模型上怎么铺的。
// ==========================================================================

Shader "Study/W03_UVColor"
{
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
            Name "UVColor"
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM
            #pragma target 3.0
            #pragma vertex   vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            struct Attributes
            {
                float4 positionOS : POSITION;
                float2 uv         : TEXCOORD0;   // ← 模型自带的 UV
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float2 uv         : TEXCOORD0;
            };

            Varyings vert (Attributes v)
            {
                Varyings o;
                o.positionCS = TransformObjectToHClip(v.positionOS.xyz);
                o.uv = v.uv;
                return o;
            }

            half4 frag (Varyings i) : SV_Target
            {
                // 把 UV 直接当颜色：红 = u，绿 = v，蓝 = 0
                return half4(i.uv.x, i.uv.y, 0.0, 1.0);
            }
            ENDHLSL
        }
    }
}
