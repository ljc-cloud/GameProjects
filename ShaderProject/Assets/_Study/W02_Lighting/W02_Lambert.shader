// ==========================================================================
//  W02 · 点积 → Lambert 光照
//
//  现在两样东西都有了：
//    法线 N   —— 表面朝哪          (每个点一个)
//    光照方向 L —— 从物体指向光源   (整个场景一个)
//
//  把它们做点积 dot(N, L)，得到的值表示"这个点有多正对光源"：
//      1  = 正对 → 最亮
//      0  = 侧对 → 不亮
//     -1  = 背对 → 不亮
//
//  Lambert 光照就是：取点积的正数部分（负数当 0，因为背面没有光）。
//      float NdotL = saturate(dot(N, L));
//
//  _RawMode = 1 时不做钳制，把负数也显示出来（*0.5+0.5），
//  能看到背面其实是"负的亮度"——这些负值是被 saturate 砍掉的。
// ==========================================================================

Shader "Study/W02_Lambert"
{
    Properties
    {
        _RawMode ("0 = 光照（负数钳到 0）/ 1 = 显示点积原值", Range(0, 1)) = 0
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
            Name "Lambert"
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM
            #pragma target 3.0
            #pragma vertex   vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float _RawMode;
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
            };

            Varyings vert (Attributes v)
            {
                Varyings o;
                o.positionCS = TransformObjectToHClip(v.positionOS.xyz);
                o.normalWS   = TransformObjectToWorldNormal(v.normalOS);
                return o;
            }

            half4 frag (Varyings i) : SV_Target
            {
                // 表面朝向（世界空间）—— 先归一化，插值后长度会变
                float3 N = normalize(i.normalWS);

                // 光源方向（从物体指向光）
                Light mainLight = GetMainLight();
                float3 L = normalize(mainLight.direction);

                // 点积：这个点有多正对光源
                float NdotL = dot(N, L);

                float v;
                if (_RawMode > 0.5)
                {
                    // 原值：-1~1 → 0~1，负数显示成暗灰
                    v = NdotL * 0.5 + 0.5;
                }
                else
                {
                    // Lambert：负数当 0（背面没光）
                    v = saturate(NdotL);
                }

                return half4(v, v, v, 1.0);
            }
            ENDHLSL
        }
    }
}
