# Unity URP Shader 自学路线图

> 工程：`ShaderProject` · Unity 2022.3.62f3c1 · URP 14.0.12 · Shader Graph 14.0.12
> 目标：从「看懂」到「能改」再到「能独立写」，14 周，每周 6–8 小时。
> 用法：每周完成后把对应 `[ ]` 改成 `[x]`，截图存档，一次 commit。
> **进度总表与接手说明以仓库根 [`README.md`](../../README.md) 为准，本文件是细则。**

---

## 一、现状体检

| 项 | 当前状态 | 对学习的影响 |
|---|---|---|
| 渲染管线 | URP 14.0.12，已分配 `Assets/Settings/URP-HighFidelity.asset` | 可以直接学 URP 写法，不用自己搭管线 |
| 色彩空间 | **Linear** | ✅ 正确，PBR/光照计算不会出现"发灰"问题 |
| HDR | 开启 | ✅ Bloom、自发光效果能正常工作 |
| MSAA | 4x | 略影响性能分析结论，分析 Overdraw 时注意 |
| SRP Batcher | 开启 | ⚠️ 手写 shader 必须把所有材质属性放进 `CBUFFER_START(UnityPerMaterial)`，否则批处理失效 |
| **Depth Texture** | **关闭** | ❌ 所有屏幕空间效果（描边、深度淡出、软粒子、热浪）都做不了，**第 0 周第一件事** |
| **Opaque Texture** | **关闭** | ❌ 折射、毛玻璃、扭曲效果做不了，一并打开 |
| 场景 | `Assets/Scenes/SampleScene.unity`：Main Camera + Directional Light + Global Volume | 空白起始场景，够用 |
| 着色器 | 无任何自定义 shader / shader graph | 干净起步 |
| 输入 | 旧版 Input Manager | 与 shader 学习无关，不用管 |

**只开 URP Asset 不生效的情况**：`Depth Texture` 必须在**当前分配的** `URP-HighFidelity.asset` 上勾，勾 `URP-Balanced` 是没用的。

---

## 二、目标与验收标准

按三档能力推进，每档都有可验证的产出物：

| 档位 | 能力 | 验收方式 |
|---|---|---|
| L1 看懂 | 看到别人的 shader 能说出每行在干什么 | 给一段 URP 社区 shader，逐行注释 |
| L2 能改 | 拿到教程/商店的 shader 能改参数、改效果 | 把 3 个别人的 shader 改成自己的效果 |
| L3 能写 | 从零写光照、透明、屏幕空间效果，且知道自己写的有多快 | 独立完成综合 Showcase |

**不建议的学法**：只看视频不动手。shader 是「改了立刻能看到」的领域，反馈循环越短学得越快 —— 每个知识点都要落到一个能看到效果的场景里。

---

## 三、总览

| 阶段 | 周次 | 主题 | 核心问题 |
|---|---|---|---|
| 阶段 0 | W0 | 环境与调试 | 我怎么知道 shader 哪里错了？ |
| 阶段 1 | W1–W3 | 图形学地基 | 顶点怎么变成像素？颜色怎么算出来？ |
| 阶段 2 | W4–W6 | Shader Graph 熟练 | 能不能不写代码就做出效果？ |
| 阶段 3 | W7–W9 | 手写 URP HLSL | 节点背后到底发生了什么？ |
| 阶段 4 | W10–W12 | 特效与屏幕空间 | 怎么做出游戏里那种炫的效果？ |
| 阶段 5 | W13–W14 | 性能与综合 | 我的 shader 在手机上跑得动吗？ |

**贯穿原则**：阶段 2 用 `Shader Graph` 快速获得成就感，阶段 3 立刻用 HLSL 重写同样效果 —— 同一个效果写两遍（可视化 / 代码），是从"会用工具"跨到"懂原理"最省时间的路径。

---

## 四、每周任务卡

### 阶段 0 · 环境（W0，约 2 小时）✅ 已完成 2026-12-11

- [x] 在三个 URP Asset 上勾选 **Depth Texture**、**Opaque Texture**（当前生效的是 `URP-HighFidelity`，但质量等级可切换，三个都改才不会被坑）
- [x] 新建 `Assets/_Study/` 作为学习区（下划线置顶，和工程资源分开）
- [x] 打开 **Window → Analysis → Frame Debugger**，跑一次 SampleScene，认出 `DrawOpaqueObjects` / `DrawTransparentObjects` / `CopyDepth`
- [x] 故意写一个语法错误的 shader，观察 Console 报错行号怎么定位
- [ ] 装 **RenderDoc**（可选，阶段 5 才用得上）

**实际耗时比预估长**，岔路出在 `CopyDepth` 找不到：Renderer 上默认启用的 SSAO 用的是 Depth Normals 输入，管线因此改走 `DepthNormalPrepass`，`CopyDepth` 根本不会入队。关掉 SSAO 后恢复标准路径。这条经验已记入下方坑清单。

**另一个副产品**：`BreakMe` 里我埋的"第三个错误"其实是 warning（隐式截断），不是 error —— HLSL 允许 `float3 → float2` 截断，只报警告。已更正该文件。

**产出**：一帧 Frame Debugger 的截图，标出各 Pass 顺序。

---

### 阶段 1 · 图形学地基（W1–W3）

#### W1 · 坐标空间与变换 ✅ 已完成 2026-12-11

学：Object → World → View → Clip → NDC → Screen；`UNITY_MATRIX_MVP` 已经过时，URP 用 `TransformObjectToHClip`；法线要用 `TransformObjectToWorldNormal`（非等比缩放下不能直接用模型矩阵）。

做：`Assets/_Study/W01_Coordinate/`
- [x] 写一个 Unlit shader，输出**世界空间坐标当颜色**（`i.worldPos.xyz * 0.1`）
- [x] 改成输出**模型空间**坐标，对比两者差异，理解为什么移动物体会让颜色变化
- [x] 画一个 3x3 的方块阵列，观察同一 shader 在每个物体上的表现

验收：能对着画面解释「为什么这个物体的红色是 1.2 而那个是 -0.3」。

**实际产物**
- `W01_VertexRamp.shader`：8 个顶点 → 整面渐变，先建立"顶点着色器只跑 8 次、片元着色器跑几万次"的直觉
- `W01_SpaceModes.shader`：三档切换（模型 / 世界 / 距相机多远），靠 `_Mode` 滑条对比
- 关键理解：`positionOS` 是"顶点在物体自己身上"的坐标，与物体被摆在哪无关；"在哪"存在 Transform 里，只有 `TransformObjectToWorld` 才把它加进去
- 相机也是物体 → 观察空间的数值随相机移动而变，世界空间不变

**教学调整**：一开始讲太快（默认对方懂"顶点/矩阵/插值"），后来改为先给现象、再定义每个词，效果明显好转。后续按"一次只讲一个概念 + 一个 2 分钟实验 + 一个检验问题"的节奏走。

坑：`_WorldSpaceCameraPos` 是 `float3` 但常被当 `float4` 用；`mul` 与 `UnityObjectToClipPos` 的顺序。

#### W2 · 光照数学 ✅ 已完成 2026-12-21

学：Lambert（`N·L`）、Blinn-Phong（`N·H`）、Fresnel（`1 - N·V`）、法线归一化为什么不能省。

> 更正（原先写的 `_WorldSpaceLightPos0` / `_LightColor0` 是内置管线变量，URP 里没有）：
> URP 用 `GetMainLight()`（内部读 `_MainLightPosition` / `_MainLightColor`，见 `Input.hlsl`、`RealtimeLights.hlsl`）。
> 方向光的 `.direction` 是**从物体指向光源**的方向（CPU 端取 `-light.forward`，`InitializeLightConstants_Common` 第 1751 行）。

做：`W02_Lighting/`
- [x] 法线：`W02_NormalColor` — 球是渐变、Cube 每面纯色；旋转时世界法线变、模型法线不变（球因旋转对称而看不出变化）
- [x] 光照方向：`W02_LightDirection` — 把 `GetMainLight().direction` 当颜色画；旋转 Directional Light 看整体变色
- [x] 点积 → Lambert：`W02_Lambert` — `N·L`，`saturate` 钳负数；`_RawMode` 可看负数
- [x] 手写 Blinn-Phong：`W02_BlinnPhong` — Lambert + 高光（半角向量）+ 环境光
- [x] 加上 Fresnel 边缘光：`N·V`，`pow(1 - N·V, _FresnelPower)`；与灯无关（公式里没有 L）
- [x] 放到多个球上，和 URP 内置 `Lit` 对比

**对比 Lit 得到的三条差距**（= 后面 W7–W9 要补的）：
- **额外光源**：我们只调 `GetMainLight()`；Lit 还会遍历 `GetAdditionalLightsCount()/GetAdditionalLight()` 并算距离衰减
- **阴影**：`GetMainLight()` 无参版本的 `shadowAttenuation = 1`；要阴影需 `TransformWorldToShadowCoord` + 带参 `GetMainLight(shadowCoord)` + `multi_compile _MAIN_LIGHT_SHADOWS*`
- **环境反射**：我们只有常量 `_BaseColor * _Ambient`；Lit 采样天空盒/Reflection Probe（IBL）
- **高光模型**：Blinn-Phong（经验公式） vs PBR（GGX 微表面 + 能量守恒）

验收：能说清 `N·L` 为什么在背面会变成 0、以及为什么高光要用半角向量。

#### W3 · 纹理、法线、色彩 ✅ 已完成 2026-12-31

学：UV 采样、`sRGB`/Linear、纹理 Import Settings（Normal map 必须选 `Normal map` 类型）、Mipmap 与各向异性、TBN 矩阵。

做：`W03_Texture/`
- [x] 基础贴图 + 法线贴图 + 高光贴图的标准材质（手写）：`W03_LitTextured`
- [x] 故意把法线贴图按 `Default` 类型导入，观察光照错误，再改回 `Normal map` 对比（凹凸明显变弱）
- [x] 做一张平铺地面，调 `Tiling/Offset`，理解 `TRANSFORM_TEX`（Tiling 0 时 UV 恒为 Offset → 纯色）

**实际产物**
- `W03_UVColor`（UV 当颜色）、`W03_TextureSample`（采样 + Tiling）、`W03_LitTextured`（基础贴图 + 法线贴图 TBN + 高光贴图 + Blinn-Phong）、`W03_NormalMapVisual`（只显示法线）
- 测试图：`W03_Checker.png`（棋盘 + 红/绿方向条）、`W03_GlossMap.png`（四段灰度）、`W03_NormalMap.png`（4×4 凸点）

**容易错的点（都已验证）**
- 法线贴图必须 `Texture Type = Normal map`：Unity 会**关 sRGB** 并把 x 存进 alpha（DXT5nm）；Default 类型下 `UnpackNormal` 解错，凹凸变弱
- **颜色贴图 sRGB 开，数据贴图 sRGB 关**：GlossMap 作为数据贴图必须关 sRGB（0.5 应该是 0.5，不是被 gamma 转成 0.21）
- 内置 Cube 六个面的 UV 方向不统一（有的镜像），观察方向性图案时注意
- 片元着色器的输入 `positionCS.xy` 是像素坐标（W1 的坑，复习时用户已忘，需再提）

**未做的可选项**：材质在 4 个混合光源下正常（需要多光源循环，留到 W7–W9）。

---

### 阶段 2 · Shader Graph 熟练（W4–W6）

#### W4 · Shader Graph 基础 ✅ 已完成 2026-12-31

- [x] 新建 `Shader Graph → URP → Unlit`，认全 Master Stack 的 Vertex/Fragment 两段
- [x] 把 W2 的 Blinn-Phong 用节点复刻一遍（这一步会暴露所有"我以为我懂了"的地方）
- [x] 练习：属性（Float/Color）、Subgraph（`W04_HalfVector`）、Preview 窗口

**踩到的两个 Shader Graph 专属坑**
- **`Main Light Direction` 节点返回的是光传播方向**（`-GetMainLight().direction`，`ShaderGraphFunctions.hlsl`），与手写 URP 的「指向光源」相反 → 要加 `Negate` 节点
- **某个输入没接线 → 节点用默认值（多为 0）**，画面一片黑；排查靠看端口有没有连线（这次是漫反射路径的第二个 Negate 输入没接）

**实际产物**：`W04_GraphBasic/W04_First.shadergraph`（Unlit + Lambert + Blinn-Phong 高光）、`W04_HalfVector.shadersubgraph`（L+V → Normalize → H）

#### W5 · 从 Unlit 到 Lit

- [ ] `URP → Lit`：用 `Base Color / Metallic / Smoothness / Normal / Emission` 五个输入做一个金属球和塑料球
- [ ] 做 **Toon 三色阶**：`Smoothstep` 硬切（`Custom Function` 节点或纯节点实现）
- [ ] 加描边（Inverted Hull：沿法线外扩）

#### W6 · 顶点动画与噪声

- [ ] 顶点位移：草叶风摆（`Time` + 正弦 + 高度遮罩）
- [ ] 噪声：用 `Gradient Noise` 做岩浆流动、云层
- [ ] 把常用节点封装成 **Subgraph**：`ToonRamp`、`WindVertex`、`FresnelRim`

**阶段验收**：一个「卡通角色 + 风摆草地」的场景，全用 Shader Graph 完成。

---

### 阶段 3 · 手写 URP HLSL（W7–W9）

> 这一阶段是分水岭。核心动作：**把阶段 2 的每个效果用代码重写一遍**。

#### W7 · URP shader 骨架

学：
```hlsl
Tags { "RenderType"="Opaque" "RenderPipeline"="UniversalPipeline" "Queue"="Geometry" }
HLSLINCLUDE
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
CBUFFER_START(UnityPerMaterial)   // SRP Batcher 的命门
    float4 _BaseMap_ST;
CBUFFER_END
ENDHLSL
Pass { Tags{"LightMode"="UniversalForward"} ... }
```

- [ ] 用代码复刻 W5 的 Toon shader
- [ ] 故意把属性挪出 CBUFFER，在 Inspector 看 SRP Batcher 的 `Not compatible` 提示，理解原因
- [ ] 读一遍 URP 14 的 `Lit.shader` 结构（`Packages/com.unity.render-pipelines.universal/Shaders/Lit.shader`）

#### W8 · 调用 URP 光照

- [ ] `GetMainLight()` / `GetAdditionalLight()` / `Lighting.hlsl` 里的 `LightingLambert`
- [ ] 阴影采样：`TransformWorldToShadowCoord` + `MainLightRealtimeShadow`
- [ ] 正确处理 `_MAIN_LIGHT_SHADOWS` / `_ADDITIONAL_LIGHTS` / `_SHADOWS_SOFT` 等 Keyword
- [ ] 加一个 `#pragma multi_compile` 让 shader 支持多光源变体

#### W9 · 透明与渲染队列

- [ ] `Queue=Transparent` + `ZWrite Off` + `Blend SrcAlpha OneMinusSrcAlpha` 的玻璃
- [ ] Alpha 预乘、双重渲染问题（先画背面再画正面）
- [ ] 软粒子：用 `_CameraDepthTexture` 做深度淡出
- [ ] 能量护罩：Fresnel + 扫描线 + 加法混合

**阶段验收**：能不看教程，从空文件写出一个带透明、光照、阴影的 shader。

---

### 阶段 4 · 特效与屏幕空间（W10–W12）

#### W10 · 溶解与顶点特效

- [ ] 溶解：噪声阈值 + 边缘 `Step` 发光 + `Clip` 丢弃
- [ ] 顶点抖动（Hit 效果）、顶点爆炸
- [ ] 挤压缩放（Bevel 效果，用来做「蓄力」）

#### W11 · 屏幕空间效果

- [ ] 折射/扭曲：采样 `_CameraOpaqueTexture` + 法线扰动
- [ ] 热浪：`GrabPass` 在 URP 不可用，必须走 Opaque Texture
- [ ] 深度描边：`_CameraDepthTexture` + Sobel / Roberts Cross
- [ ] 水面：多层法线滚动 + 深浅水色 + 泡沫 + 折射

#### W12 · Renderer Feature 与全屏后处理

- [ ] 写 `ScriptableRendererFeature` + `ScriptableRenderPass`，用 `Blitter.BlitCameraTexture` 做全屏 Blit
- [ ] 做 2 个后处理：色调分离（Posterize）、毛玻璃（模糊 + 色差）
- [ ] 在 URP Asset 的 Renderer 上挂载，理解 `RenderPassEvent` 的时机

**阶段验收**：一个「水 + 溶解 + 描边」三合一场景。

---

### 阶段 5 · 性能与综合（W13–W14）

#### W13 · 性能

- [ ] Shader Variant 爆炸：`multi_compile` vs `shader_feature`，看打包后的变体数量
- [ ] SRP Batcher 兼容性检查（Inspector 面板提示）
- [ ] GPU Instancing 与 SRP Batcher 不能同时生效的原因
- [ ] Overdraw 分析（Scene View 的 Overdraw 模式）
- [ ] 移动端降级：`half`/`fixed` 精度、`#pragma target 3.0`、关掉 HDR

#### W14 · 综合 Showcase

做一个场景，包含：
- [ ] Toon 角色 + 描边
- [ ] 水面（折射 + 泡沫）
- [ ] 溶解效果（配一个按键触发）
- [ ] 一个全屏后处理（毛玻璃或色调分离）
- [ ] 写 `README.md`：每个效果的截图 + 三角面数 + Draw Call + 目标机帧率

---

## 五、目录与提交约定

```
Assets/
├── _Study/                    ← 学习区，按周编号
│   ├── W01_Coordinate/
│   ├── W02_Lighting/
│   └── ...
├── _Showcase/                 ← 阶段性验收场景
├── Settings/                  ← URP 资产（已有）
└── Scenes/                    ← 正式场景（已有）
```

- 每周末：**一张截图 / 一段 5 秒录屏** 存进对应周目录，然后
  ```
  W05: toon 三色阶 + 描边
  ```
- 分支可选：`study/w05-toon`，但个人自学直接在 `main` 上也行，先别被流程拖住

---

## 六、资源清单

**必看（按顺序）**
1. **Catlike Coding** — https://catlikecoding.com/unity/tutorials/ 的 *Scriptable Render Pipeline* 系列，官方 URP 版本对应 2022.3
2. **Ben Cloward**（YouTube）— 从概念到 Shader Graph 的完整系列，讲"为什么"讲得最好
3. **Unity URP 官方手册** — https://docs.unity3d.com/Packages/com.unity.render-pipelines.universal@14.0/manual/index.html
4. **《Unity Shader 入门精要》**（冯乐乐）— 基于内置管线，**概念完全通用**，读的时候把 `UnityCG.cginc` 换成 URP 的 `Core.hlsl`

**数学**
- Freya Holmér 的 *Math for Game Devs*（YouTube）— 点积/叉积/矩阵直觉，比教材快
- *3D Math Primer for Graphics and Game Development* — 当字典查

**找灵感 / 抄作业（正常学习手段）**
- **Shadertoy** — https://www.shadertoy.com/：GLSL，语法差异小，主要学思路
- **The Book of Shaders** — https://thebookofshaders.com/：噪声、SDF、程序化纹理讲得极透
- **Unity URP Samples** — Unity 官方的 URP 示例工程，看生产级写法

**工具**
- **Frame Debugger**：Unity 自带，看 Draw Call 与 Pass 顺序
- **RenderDoc**：真机/独立包抓帧，分析明显
- **Shader Graph 的 Preview**：调试节点最直接

---

## 七、常见坑清单（踩到一个划掉一个）

- [ ] 法线贴图 Import Settings 没设成 `Normal map`，光照一片死黑
- [ ] 忘了 `CBUFFER_START(UnityPerMaterial)`，SRP Batcher 失效、性能莫名下降
- [ ] 透明 shader 没写 `ZWrite Off`，导致互相遮挡穿插
- [ ] `Queue` 写错，半透明物体在所有不透明物体之前渲染
- [ ] 采样 `_CameraDepthTexture` 但 URP Asset 没勾 Depth Texture
- [ ] **Frame Debugger 里找不到 `CopyDepth`**：若 Renderer 上开了 SSAO 这类需要 Depth Normals 的特性（`ConfigureInput(ScriptableRenderPassInput.Normal)`），管线会强制走 `DepthNormalPrepass`，`requiresDepthCopyPass` 恒为 false，CopyDepth 从不入队（`UniversalRenderer.cs:692 / 860 / 1151`）。要找的是 `DepthNormalPrepass`
- [ ] MSAA 开启时深度可能走 resolve-in-copy 路径，`CopyDepth` 的 Render Target 尺寸/内容与预期不同
- [ ] `Linear` 色彩空间下把 `sRGB` 贴图当线性数据（颜色发灰/过亮）
- [ ] **片元着色器里的 `positionCS` 是屏幕像素坐标，不是 −1~1 的裁剪坐标**。照顶点阶段的公式写 `xy / w * 0.5 + 0.5`，会得到几万这么大的数、全部被截成 1 → 整个物体变成纯黄。片元里应写 `positionCS.xy / GetScaledScreenParams().xy`，或直接用 `GetNormalizedScreenSpaceUV()`（`UniversalRenderer` 内部就是除法 + 平台 Y 翻转）。判据：**出现无过渡的纯色，先怀疑数值溢出**
- [ ] 用了内置管线 API（`UnityObjectToClipPos` / `_MainTex` 直接用）— URP 里要么没定义要么语义不同
- [ ] `#pragma multi_compile` 忘了声明，阴影/多光源不生效
- [ ] 顶点色/UV 通道用错通道号（`TEXCOORD0` vs `TEXCOORD1`）

---

## 八、第一条命令（现在就能做）

```powershell
# 开新分支开始学（可选）
git checkout -b study/w01

# 建学习区目录
New-Item -ItemType Directory -Force ShaderProject\Assets\_Study\W01_Coordinate

# 然后打开 Unity，先勾 Depth Texture / Opaque Texture
```

不建分支也行，直接 `main`，先把 W0 的 4 项打完。
