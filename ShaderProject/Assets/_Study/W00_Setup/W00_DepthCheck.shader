// ==========================================================================
//  W00 · 深度可视化验证 Shader
//
//  用途：证明 Depth Texture 真的被渲染并传到了 shader 里。
//        一个 Quad + 这个材质 = 把整个画面的深度画成灰度。
//
//  为什么是 Transparent 队列（重要，别改成 Opaque）：
//    URP 的 Pass 顺序是  不透明物体 -> CopyDepth -> 天空盒 -> 透明物体
//    CopyDepth 发生在不透明物体"之后"，所以不透明物体采样 _CameraDepthTexture
//    拿到的是上一帧的深度（第一帧就是空的）。只有透明物体才能采样到当前帧。
//    这就是"我在不透明材质里读深度，结果全黑/全白"这个经典问题的根因。
// ==========================================================================

Shader "Study/W00_DepthCheck"
{
    Properties
    {
        [Header(Depth Mode)]
        // 0 = 显卡原始深度：非线性，近处挤在一起，几乎全白
        // 1 = 线性深度（米）：距离均匀分布，能看出远近
        _LinearMode ("0 = 原始深度 / 1 = 线性米", Range(0, 1)) = 1
        _DepthScale ("线性模式：最远可见距离（米）", Range(1, 200)) = 30
    }

    SubShader
    {
        Tags
        {
            "RenderType"     = "Transparent"
            "Queue"          = "Transparent"
            "RenderPipeline" = "UniversalPipeline"
        }

        Pass
        {
            Name "DepthCheck"
            Tags { "LightMode" = "UniversalForward" }

            ZWrite Off
            ZTest Always    // 调试用：永远画在最前面，避免被场景物体挡住
            Cull Off
            Blend Off

            HLSLPROGRAM
            #pragma target 3.0
            #pragma vertex   vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // 提供 _CameraDepthTexture 与 SampleSceneDepth()
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float _LinearMode;
                float _DepthScale;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
            };

            Varyings vert (Attributes v)
            {
                Varyings o;
                o.positionCS = TransformObjectToHClip(v.positionOS.xyz);
                return o;
            }

            half4 frag (Varyings i) : SV_Target
            {
                float2 uv = GetNormalizedScreenSpaceUV(i.positionCS);

                // 原始深度：0~1，但在透视投影下非线性（近处精度极高，远处全挤在 1 附近）
                float raw = SampleSceneDepth(uv);

                // 换算成"到相机的实际距离（米）"，这才是能拿来做效果的数值
                float eye = LinearEyeDepth(raw, _ZBufferParams);

                // 想不起来的同学：《线性归一化》版本是 Linear01Depth(raw, _ZBufferParams)
                float v = lerp(raw, saturate(eye / max(_DepthScale, 0.01)), _LinearMode);

                float3 c = lerp(float3(0.15, 0.15, 0.15), float3(1, 1, 1), v);

                // 反转 Z（URP 默认开）：深度缓冲清屏值是 0，代表"无穷远 / 背后没有物体"
                // 所以红色 = 这个像素背后没有几何体，不是采样失败
                if (raw < 1e-6) c = float3(0.6, 0.05, 0.05);

                return half4(c, 1.0);
            }
            ENDHLSL
        }
    }

    Fallback Off
}
