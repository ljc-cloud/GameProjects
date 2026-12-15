// ==========================================================================
//  W02 · 光照方向
//
//  W2 第 1 步我们搞懂了"法线 = 表面朝哪"。
//  这一步是另一半：光也有方向。
//
//  Directional Light（方向光）——
//    像太阳，所有光线都是**平行**的，只有一个方向。
//    它的方向由它在场景里的旋转决定。
//
//  GetMainLight() 是 URP 给的工具，返回场景里"主光源"的信息。
//  mainLight.direction 是 **从物体指向光源** 的方向（注意不是光射来的方向）。
//  它在内部读的是 _MainLightPosition（URP 在 CPU 端算好塞进去的）。
//
//  这个 shader 还是老办法：把方向当颜色画出来。
//    红 = x  绿 = y  蓝 = z
//  旋转 Directional Light，整个物体颜色一起变。
// ==========================================================================

Shader "Study/W02_LightDirection"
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
            Name "LightDirection"
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM
            #pragma target 3.0
            #pragma vertex   vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // 提供 GetMainLight()。核心库不自动带光照，要自己 include
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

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
                // 拿到场景主光源
                Light mainLight = GetMainLight();

                // 方向光的方向（从物体指向光源）
                float3 L = mainLight.direction;

                // 方向当颜色：-1~1 → 0~1
                return half4(L * 0.5 + 0.5, 1.0);
            }
            ENDHLSL
        }
    }
}
