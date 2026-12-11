// ==========================================================================
//  W01 · 模型空间 / 世界空间 / 观察空间
//
//  _Mode = 0 → 模型空间：顶点相对于"物体自己中心"的坐标
//  _Mode = 1 → 世界空间：顶点相对于"场景原点"的坐标
//  _Mode = 2 → 观察空间：显示"这个像素离相机多远"（近=白，远=黑）
//
//  三种坐标描述的都是同一个点，只是"以谁为原点"不同。
//
//  前两种的差别：
//    模型空间 9 个方块看起来一样（每个都在算自己身上，与位置无关）
//    世界空间 9 个方块各不相同（坐标锚定在场景原点）
//
//  第三种的特殊之处：
//    它依赖于相机。移动相机，同一批物体会得到不同的数值 ——
//    因为"以相机为原点"这件事变了。
// ==========================================================================

Shader "Study/W01_SpaceModes"
{
    Properties
    {
        _Mode  ("0 = 模型 / 1 = 世界 / 2 = 距相机多远", Range(0, 2)) = 1
        _Scale ("坐标缩放（模式 0/1 用）", Range(0.05, 1)) = 0.25
        _ViewRange ("最远可见距离，米（模式 2 用）", Range(1, 100)) = 30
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
            Name "SpaceModes"
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM
            #pragma target 3.0
            #pragma vertex   vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float _Mode;
                float _Scale;
                float _ViewRange;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;   // 顶点进来时就是"模型空间坐标"
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 localPos   : TEXCOORD0;  // 模型空间
                float3 worldPos   : TEXCOORD1;  // 世界空间
                float3 viewPos    : TEXCOORD2;  // 观察空间
            };

            Varyings vert (Attributes v)
            {
                Varyings o;

                // 直接跳到最终结果：裁剪空间（后面几周才细讲）
                o.positionCS = TransformObjectToHClip(v.positionOS.xyz);

                // 同一个顶点的三种坐标
                o.localPos = v.positionOS.xyz;
                o.worldPos = TransformObjectToWorld(v.positionOS.xyz);
                o.viewPos  = TransformWorldToView(o.worldPos);

                return o;
            }

            half4 frag (Varyings i) : SV_Target
            {
                // ---- 模式 2：只看"离相机多远" ----
                if (_Mode > 1.5)
                {
                    // Unity 的观察空间里，相机前方是负 z，
                    // 所以取负号，把"前方 10 米"变成 +10
                    float distance = -i.viewPos.z;
                    float v = saturate(distance / max(_ViewRange, 1.0));
                    return half4(v, v, v, 1.0);   // 灰阶：近=黑，远=白
                }

                // ---- 模式 0 / 1：把坐标当颜色 ----
                float3 p = lerp(i.localPos, i.worldPos, _Mode);
                return half4(saturate(p * _Scale + 0.5), 1.0);
            }
            ENDHLSL
        }
    }
}
