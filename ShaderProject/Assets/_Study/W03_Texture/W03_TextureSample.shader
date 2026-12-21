// ==========================================================================
//  W03 · 采样纹理
//
//  第一步我们验证了 UV 就是纹理图上的坐标。
//  这一步把一张真正的图片贴上去：
//      用 UV 去图片里取像素，取出来的颜色就是表面颜色。
//
//  三行代码就够了：
//      TEXTURE2D(_BaseMap);                      // 声明一张纹理
//      SAMPLER(sampler_BaseMap);                 // 声明它的采样器
//      SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, uv)   // 用 uv 取颜色
//
//  （这套宏是 Unity 跨平台写法；不同图形 API 的采样语法不一样，宏帮你抹平）
//
//  注意：还没有加光照，只画贴图本身——所以画面看起来是“发光”的平面图，
//        后面会把 W2 的 Blinn-Phong 和它合起来。
//
//  Tiling / Offset：
//      Tiling 和 Offset 在材质面板里改，最终 UV 是
//          uv * _BaseMap_ST.xy + _BaseMap_ST.zw
//      TRANSFORM_TEX 这个宏就是帮你做这一步的。
//      Tiling = 2 → 贴图平铺 2 次；Tiling = 0.5 → 贴图放大一倍（只看一半）
//      Offset = 0.5 → 图案向右/向上平移半个贴图
// ==========================================================================

Shader "Study/W03_TextureSample"
{
    Properties
    {
        _BaseMap ("贴图", 2D) = "white" {}
        _BaseColor ("染色", Color) = (1, 1, 1, 1)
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
            Name "TextureSample"
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM
            #pragma target 3.0
            #pragma vertex   vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            TEXTURE2D(_BaseMap);
            SAMPLER(sampler_BaseMap);

            CBUFFER_START(UnityPerMaterial)
                float4 _BaseMap_ST;   // 贴图的 Tiling / Offset（下一步用）
                float4 _BaseColor;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float2 uv         : TEXCOORD0;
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

                // 原 UV 乘 Tiling 加 Offset —— 材质面板里的 Tiling/Offset 从这里生效
                o.uv = TRANSFORM_TEX(v.uv, _BaseMap);

                return o;
            }

            half4 frag (Varyings i) : SV_Target
            {
                // 用 uv 在贴图上取颜色
                half4 texColor = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv);

                return texColor * _BaseColor;
            }
            ENDHLSL
        }
    }
}
