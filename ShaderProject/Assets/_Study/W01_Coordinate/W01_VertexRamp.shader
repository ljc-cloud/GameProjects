// ==========================================================================
//  W01 · 顶点 → 像素 可视化
//
//  这个 shader 只有一个目的：让你亲眼看到
//    「顶点着色器在 8 个顶点上跑 → 片元着色器在几万个像素上跑」
//  中间那段"凭空出现"的值，是 GPU 光栅化时插值出来的。
//
//  用法：贴到任意 Cube 上，Cube 的每个面会显示平滑渐变。
//        ——8 个顶点，却有整面的渐变，说明像素上的值不是从顶点直接搬来的。
// ==========================================================================

Shader "Study/W01_VertexRamp"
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
            Name "VertexRamp"
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM
            #pragma target 3.0
            #pragma vertex   vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            struct Attributes
            {
                float4 positionOS : POSITION;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 localPos   : TEXCOORD0;
            };

            // ---------------- 顶点着色器 ----------------
            // 对每个顶点执行一次。Cube 只有 8 个顶点，所以只跑 8 次。
            Varyings vert (Attributes v)
            {
                Varyings o;
                o.positionCS = TransformObjectToHClip(v.positionOS.xyz);

                // Unity 的 Cube 模型空间范围是 -0.5 ~ 0.5
                // 这里把顶点自己的坐标原样传下去，不做任何颜色计算
                o.localPos = v.positionOS.xyz;
                return o;
            }

            // ---------------- 片元着色器 ----------------
            // 对屏幕上被这个三角形覆盖的每个像素执行一次 —— 几万次。
            // 注意：i.localPos 不是任何顶点的值，
            //       而是 GPU 在光栅化时按重心坐标插值出来的中间值。
            half4 frag (Varyings i) : SV_Target
            {
                // -0.5~0.5  →  0~1，直接当 RGB
                return half4(i.localPos + 0.5, 1.0);
            }
            ENDHLSL
        }
    }
}
