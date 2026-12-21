// ==========================================================================
//  W03 · 贴图 + 光照（标准材质雏形）
//
//  把 W2 的光照和 W3 的贴图合起来：
//      贴图颜色 = 物体的固有色（albedo）
//      漫反射 = albedo * 光照颜色 * (N·L)
//      环境光 = albedo * _Ambient
//      高光   = 光照颜色 * pow(N·H, _Gloss)   ← 目前还是白色，下一步用高光贴图控制
//
//  这就是"标准材质"的基本结构：一张基础色贴图 + 一个光照模型。
// ==========================================================================

Shader "Study/W03_LitTextured"
{
    Properties
    {
        _BaseMap ("基础贴图", 2D) = "white" {}
        _BaseColor ("染色", Color) = (1, 1, 1, 1)
        _Ambient ("环境光强度", Range(0, 1)) = 0.1
        _Gloss ("高光锐度", Range(1, 256)) = 32
        _SpecStrength ("高光强度", Range(0, 2)) = 1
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
            Name "LitTextured"
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM
            #pragma target 3.0
            #pragma vertex   vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            TEXTURE2D(_BaseMap);
            SAMPLER(sampler_BaseMap);

            CBUFFER_START(UnityPerMaterial)
                float4 _BaseMap_ST;
                float4 _BaseColor;
                float  _Ambient;
                float  _Gloss;
                float  _SpecStrength;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS   : NORMAL;
                float2 uv         : TEXCOORD0;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 normalWS   : TEXCOORD0;
                float3 positionWS : TEXCOORD1;
                float2 uv         : TEXCOORD2;
            };

            Varyings vert (Attributes v)
            {
                Varyings o;
                o.positionCS = TransformObjectToHClip(v.positionOS.xyz);
                o.normalWS   = TransformObjectToWorldNormal(v.normalOS);
                o.positionWS = TransformObjectToWorld(v.positionOS.xyz);
                o.uv         = TRANSFORM_TEX(v.uv, _BaseMap);
                return o;
            }

            half4 frag (Varyings i) : SV_Target
            {
                // 固有色：贴图 × 染色
                half4 tex = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv);
                float3 albedo = tex.rgb * _BaseColor.rgb;

                // 三个方向
                float3 N = normalize(i.normalWS);
                Light mainLight = GetMainLight();
                float3 L = normalize(mainLight.direction);
                float3 V = normalize(GetWorldSpaceViewDir(i.positionWS));

                // 漫反射 / 高光 / 环境光
                float NdotL = saturate(dot(N, L));
                float3 diffuse = albedo * mainLight.color * NdotL;

                float3 H = normalize(L + V);
                float specTerm = pow(saturate(dot(N, H)), _Gloss) * _SpecStrength;
                float3 specular = mainLight.color * specTerm;

                float3 ambient = albedo * _Ambient;

                return half4(diffuse + specular + ambient, 1.0);
            }
            ENDHLSL
        }
    }
}
