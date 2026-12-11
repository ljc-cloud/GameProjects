// ==========================================================================
//  W00 · 报错定位练习（故意写错 3 处）
//
//  怎么用：
//    1. 把这个文件改名：BreakMe.shader.txt  ->  BreakMe.shader
//    2. 切回 Unity，等它编译完，打开 Console
//    3. 看第一条报错，点它 -> Console 会跳到出错的那一行
//    4. 只修这一条，保存，看下一条
//    5. 三条全修完，Console 应该干净
//
//  这个练习的目的不是"写出一个能用的 shader"，
//  而是练"从一坨红色报错里，3 秒内定位到源码行"的手感。
//  以后你 90% 的时间都在干这件事。
//
//  提示：三条错误里，一条是纯语法，两条是 URP 特有的坑。
//  修不出来就看文件最后面的答案，但至少先试 5 分钟。
// ==========================================================================

Shader "Study/W00_BreakMe"
{
    Properties
    {
        _Color ("Color", Color) = (1, 1, 1, 1)
        _Tint  ("Tint", Range(0, 2)) = 1
    }

    SubShader
    {
        Tags { "RenderType" = "Opaque" "RenderPipeline" = "UniversalPipeline" }

        Pass
        {
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM
            #pragma vertex   vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float4 _Color;
                float  _Tint;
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
                o.uv = float3(v.uv, _Tint);
                return o;
            }

            half4 frag (Varyings i) : SV_Target
            {
                float2 screenUV = GetNormalizedScreenSpaceUV(i.positionCS);
                #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
                float d = SampleSceneDepth(screenUV);
                return _Color * (d * _Tint + i.uv.x);
            }
            ENDHLSL
        }
    }
}

// ==========================================================================
//  答案 —— 先自己修，修完再往下看
//
//  错误 1（纯语法）
//    现象：error: syntax error: unexpected token 'o'
//    原因：Varyings o 后面少了分号。
//    教训：HLSL 的报错经常指向"出错位置的下一个 token"，
//          看到 unexpected token 要往回看一行。
//
//  错误 2（URP 坑 · 未声明的纹理）
//    现象：error: undeclared identifier '_CameraDepthTexture'
//    原因：URP 不会自动把深度图塞进你的 shader，必须 include
//          "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
//    推荐写法（不要手写 .Sample，XR 下会错）：
//          #include ".../DeclareDepthTexture.hlsl"
//          float d = SampleSceneDepth(screenUV);
//    教训：内置管线里 _CameraDepthTexture 是"自动就有"的，URP 里不是。
//          这也顺带证明了：只勾 URP Asset 的 Depth Texture 不够，
//          shader 里还得主动声明并采样。
//
//  错误 3（类型不匹配）—— 更正：这一条其实是 warning，不是 error
//    现象：Shader warning: implicit truncation of vector type  (BreakMe.shader:62)
//    原因：o.uv 是 float2，右边给了 float3。HLSL 允许"隐式截断"，
//          只报警告，shader 照样编译通过、照样运行。
//    改法：o.uv = v.uv * _Tint;    // 或 float3 拆开用 .xy
//    教训：不报错 ≠ 没问题。静默截断是复杂 shader 里最难查的一类 bug，
//          Console 里只有黄色警告，很容易一路 Build 过去。
//          真正的类型 error 出现在"反向"：把 float3 赋给 float4（如 SV_POSITION），
//          那才会报 cannot implicitly convert from 'float3' to 'float4'。
//
//  额外一条（你实际踩到的）
//    现象：Shader error: Unexpected ';' in #include directive
//    原因：#include 是预处理指令，行尾不能加分号。
//    教训：预处理指令不是语句，别把 C# 的分号习惯带进来。
//
//  修完之后运行画面可能还是黑的/乱的，无所谓。
//  这个 shader 是用来练报错的，不是用来看的。
//  确认 Console 干净后，把 BreakMe.shader 删掉（或留作纪念）。
// ==========================================================================
