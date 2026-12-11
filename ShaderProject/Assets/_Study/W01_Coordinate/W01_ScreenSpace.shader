// ==========================================================================
//  W01 · 屏幕空间（坐标链的最后一段）
//
//  ⚠️ 重要提醒（第一版在这里写错过）：
//      顶点着色器和片元着色器里的 positionCS，含义是不一样的。
//
//      顶点阶段：positionCS 是"裁剪空间坐标" (x, y, z, w)，w = 离相机多远，
//                x/y 大约在 -1 ~ 1。想变成 0~1 要写  xy / w * 0.5 + 0.5
//
//      片元阶段：GPU 光栅化之后，positionCS.xy 已经是"屏幕像素坐标"
//                （比如 0~1920、0~1080），不再是 -1~1。
//                这时候再除以 w，会得到几万这么大的数，全部被截成 1
//                → 红=1、绿=1、蓝=0 → 整个物体变成纯黄。
//
//      所以在片元里要写：uv = positionCS.xy / 屏幕尺寸
//
//      这也正是 URP 的 GetNormalizedScreenSpaceUV() 内部做的事：
//          positionCS.xy * rcp(GetScaledScreenParams().xy)
//      它还额外处理了不同平台 Y 轴方向相反的问题。
// ==========================================================================

Shader "Study/W01_ScreenSpace"
{
    Properties
    {
        [Toggle] _ShowGrid ("显示 10x10 网格", Float) = 0
        [Toggle] _FlipY ("上下翻转", Float) = 0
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
            Name "ScreenSpace"
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM
            #pragma target 3.0
            #pragma vertex   vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float _ShowGrid;
                float _FlipY;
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
                // 内部完成：模型 → 世界 → 观察 → 裁剪
                o.positionCS = TransformObjectToHClip(v.positionOS.xyz);
                return o;
            }

            half4 frag (Varyings i) : SV_Target
            {
                // ---- 这里就是修正后的核心 ----
                // i.positionCS.xy : 这个像素在屏幕上的像素坐标（0~宽度，0~高度）
                // GetScaledScreenParams().xy : 屏幕宽高
                float2 uv = i.positionCS.xy / GetScaledScreenParams().xy;

                // D3D 平台下 y = 0 在屏幕顶部；想要"左下角为原点"就翻转
                uv.y = lerp(uv.y, 1.0 - uv.y, _FlipY);

                // 红色 = 左右位置，绿色 = 上下位置
                float3 color = float3(uv.x, uv.y, 0.0);

                if (_ShowGrid > 0.5)
                {
                    float2 g = frac(uv * 10.0);
                    if (g.x < 0.04 || g.y < 0.04) color = float3(1, 1, 1);
                }

                return half4(color, 1.0);
            }
            ENDHLSL
        }
    }
}
