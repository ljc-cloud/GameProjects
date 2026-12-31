# GameProjects — Unity Shader 自学仓库

> **换设备 / 新会话进来，先读这个文件。**
> 这里记录：在学什么 → 学到哪了 → 下一步做什么 → 怎么接着学/教。
> **本文件是进度的唯一真相源。任何进度变化都必须同步更新这里。**

---

## 一、这是什么仓库

一个人在**完全零基础**的情况下自学 Unity Shader，用一个空的 URP 工程做练习。

| 项 | 值 |
|---|---|
| 引擎 | Unity **2022.3.62f3c1** |
| 管线 | URP **14.0.12**（Forward），Shader Graph 14.0.12 可用 |
| 工程 | `ShaderProject/` |
| 路线图 | [`ShaderProject/Docs/Shader自学路线图.md`](ShaderProject/Docs/Shader自学路线图.md) — 14 周计划 + 坑清单 |
| 复习笔记 | [`ShaderProject/Docs/复习-W0-W3.md`](ShaderProject/Docs/复习-W0-W3.md) — W0–W3 知识点总览 + 自测题 |
| 远端 | `git@github.com:ljc-cloud/GameProjects.git`，分支 `main` |
| 提交规范 | 每周一个 commit，`feat(wXX): ...`；每次提交后 `git push` |

---

## 二、当前进度

| 周 | 内容 | 状态 | 完成日期 |
|---|---|---|---|
| W0 | 环境与调试：Frame Debugger、深度可视化、报错定位练习 | ✅ 完成 | 2026-12-11 |
| W1 | 坐标链：模型空间 / 世界空间 / 观察空间 / 屏幕空间 | ✅ 完成 | 2026-12-11 |
| W2 | 光照数学：法线 / 光照方向 / 点积·Lambert / 高光·Blinn-Phong / Fresnel | ✅ 完成 | 2026-12-21 |
| W3 | 纹理：UV ✅ / 采样 ✅ / Tiling ✅ / 贴图+光照 ✅ / 高光贴图 ✅ / 法线贴图 ⏳ 接入光照 / 色彩空间 未开始 | 🔄 **进行中** | — |
| W4–W6 | Shader Graph | ⬜ 未开始 | — |
| W7–W9 | 手写 URP HLSL | ⬜ 未开始 | — |
| W10–W12 | 特效与屏幕空间 | ⬜ 未开始 | — |
| W13–W14 | 性能与综合 | ⬜ 未开始 | — |

**最近一次更新：2026-12-21**

---

## 三、下一步：W3 纹理、法线与色彩（★ 从这里接）

**W3 进行中**。已完成并验证：

1. **UV** ✅ — `W03_UVColor` 把 UV 当颜色；Cube 每面一套 UV、球是整张展开图（有接缝）
2. **采样纹理** ✅ — `W03_TextureSample` 用 `SAMPLE_TEXTURE2D` 取 `W03_Checker.png`；确认"没光照是因为根本没算"，不是被贴图替代
3. **Tiling / Offset** ✅ — 用户答出 `Tiling=(0,0)` 时 UV 恒为 Offset、表面成纯色
4. **贴图 + 光照** ✅ — `W03_LitTextured`；用户答出贴图只进 diffuse/ambient、高光不用贴图
5. **高光贴图** ✅ — `_GlossMap` 灰度乘进高光；用户答出全黑图 = 没有高光
6. **法线贴图** — 已讲编码（R=x, G=y, B=z，0~1 存 -1~1，平坦法线 (0,0,1) → 蓝紫色）与切线空间概念；用户已答对反解 `(255,128,128)` → `(1,0,0)`

**正在做**：把法线贴图接入光照（`W03_LitTextured` 已升级：TBN + `_BumpScale` + `_UseNormalMap`），等用户验证。

**剩余**：
- [ ] 法线贴图接入光照验证（凹凸明暗、`_UseNormalMap` 0/1、`_BumpScale`）
- [ ] 故意把法线贴图按 `Default` 类型导入看错误，再改回 `Normal map` 对比
- [ ] 色彩空间（sRGB / Linear、贴图 Import 设置）

W3 文件（`ShaderProject/Assets/_Study/W03_Texture/`）：

- `W03_UVColor.shader` — UV 当颜色
- `W03_TextureSample.shader` — 采样贴图 + `TRANSFORM_TEX`
- `W03_LitTextured.shader` — 贴图 + 法线贴图（TBN）+ 高光贴图 + Blinn-Phong
- `W03_NormalMapVisual.shader` — 只显示重建后的法线（`_UseMap` 0/1 对比）
- `W03_Checker.png` — 测试棋盘（顶部红条 = v≈1，左侧绿条 = u≈0）
- `W03_GlossMap.png` — 四段竖条灰度（0.05/0.35/0.65/0.95）
- `W03_NormalMap.png` — 4×4 半球凸点法线图（512×512）

做法照旧：先给现象、一个概念配一个 ≤2 分钟实验 + 检验问题，用户答对再推进。

**W2 交付物**（`ShaderProject/Assets/_Study/W02_Lighting/`）：

- `W02_NormalColor` / `W02_LightDirection` / `W02_Lambert` / `W02_BlinnPhong`
- `W02.unity` 场景
- 与 URP `Lit` 对比的结论：缺少 **额外光源循环**、**阴影坐标/关键词**、**环境反射（IBL）**、**PBR 模型** —— 详见路线图 W2 段

**教学备注（继续遵守）**：

- 先现象后原理；一次只讲一个概念
- 给 shader 加"只看某一项"的调试开关（`_SpecOnly` / `_FresnelOnly`），效果看不见时先怀疑被别的项盖住
- 提醒用户确认在看 **Game 视图**（移动 Main Camera 不影响 Scene 视图）
- 用户会在一个概念上反复来回，不要急，保持最朴素的讲法 + 一个可操作实验
- 用户预测出错时直说，并给出可对照的代码/现象证据（如 `GetMainLight()` 的 `shadowAttenuation = 1`）

---

## 四、学习方式约定（★ 必须遵守）

用户明确说过：**"完全不懂才来自学，不要把我当成理解 Shader 的"**。目前的讲法已被验证有效：

- **一次只讲一个概念**，一个概念配一个 ≤2 分钟的操作 + 一个检验问题；用户答对再推进。
- **先让用户在 Unity 里看到现象，再解释原因**；不要一上来给定义和公式。
- **每个术语第一次出现必须先解释**（顶点、法线、点积、插值、lerp、矩阵……）。
  不要默认对方懂这些词。
- **不要一次甩多个概念 / 长表格**；用户说过"还是不清楚"就是信号，立刻换更底层的讲法。
- **文件/工具由助手来写**（shader、编辑器脚本、场景布置），用户负责操作 Unity、观察、回答检验问题。
  教学价值在"现象 ↔ 原因"的对应，不在手抄代码。
- **用户答错时换一种说法重讲**，不要把同一段话再说一遍。
- 用户偏好：少讲概念、多做实验、用生活类比（如"复印件""GPS 坐标""集体照"）。

---

## 五、环境与工程设置（已配好，不用重做）

| 设置 | 状态 | 备注 |
|---|---|---|
| 色彩空间 | Linear | 正确 |
| HDR | 开启 | |
| MSAA | 4x | |
| SRP Batcher | 开启 | 手写 shader 要写 `CBUFFER_START(UnityPerMaterial)` |
| Depth Texture | **开启**（三个 URP Asset 都开了） | 必须开在当前生效的资产上 |
| Opaque Texture | **开启**（三个都开） | |
| Opaque Downsampling | None（HighFidelity） | 做精确折射用；默认 2x |
| SSAO Renderer Feature | **已关闭** | 它的 Depth Normals 输入会让深度走 `DepthNormalPrepass`、`CopyDepth` 消失 |
| 当前质量等级 | High Fidelity → `URP-HighFidelity.asset` | 三个质量等级各绑一个 URP Asset，切换会换配置 |

**三个 URP Asset**：`URP-HighFidelity` / `URP-Balanced` / `URP-Performant`（都在 `Assets/Settings/`）
**三个 Renderer Data**：`URP-*-Renderer.asset`（带 `-Renderer` 后缀的是 Renderer，不是管线资产）

### 编辑器工具：`Tools → Shader 学习`

位于 `ShaderProject/Assets/Editor/ShaderStudySetup.cs`，5 个菜单项：

1. 开启 Depth + Opaque Texture（遍历全部 URP Asset）
2. 打印当前渲染配置（当前质量等级、生效的 URP 资产、开关状态）
3. 创建学习目录骨架（`_Study/W00..W13`、`_Showcase`）
4. 开关 SSAO 渲染特性
5. 生成 3×3 测试方块阵列（用 `W01_SpaceModes` 材质）

---

## 六、目录结构

```
D:\GameProjects\
├── .gitignore               # Unity 官方模板（适配工程在子目录）
├── .gitattributes           # 统一 LF + 二进制判定
├── README.md                # ← 本文件（进度真相源）
└── ShaderProject\
    ├── Assets\
    │   ├── Editor\ShaderStudySetup.cs      # 上面那 5 个菜单
    │   ├── _Study\
    │   │   ├── W00_Setup\                  # 深度可视化 + 报错练习
    │   │   └── W01_Coordinate\             # 坐标空间的三个 shader
    │   ├── Scenes\W00.unity, W01.unity     # 每周一个场景
    │   └── Settings\                       # URP 资产
    ├── Docs\Shader自学路线图.md             # 14 周计划 + 坑清单
    ├── Packages\, ProjectSettings\
    └── Library\                            # 未入库（.gitignore）
```

---

## 七、已经踩过的坑（详细版在路线图「坑清单」）

- **Frame Debugger 的 Pass 列表在左边**（右边是详情面板）。
  Scene 视图相机永远走 `DepthPrepass`，找不到 `CopyDepth` 时要确认展开的是 Main Camera。
- **开了 SSAO 就没有 `CopyDepth`**：它 `ConfigureInput(ScriptableRenderPassInput.Normal)`，
  管线改走 `DepthNormalPrepass`，`requiresDepthCopyPass` 恒为 false。
- **片元里的 `positionCS` 是像素坐标，不是 −1~1 裁剪坐标**。
  写 `xy/w*0.5+0.5` 会得到巨大值、全部饱和成纯黄。正确：`positionCS.xy / GetScaledScreenParams().xy`，
  或 `GetNormalizedScreenSpaceUV()`。判据：**无过渡的纯色 = 数值溢出**。
- **`_CameraDepthTexture` 在不透明物体里是上一帧的**：`CopyDepth` 跑在不透明之后。
  调试用的深度 shader 要放 Transparent 队列。
- **原始深度非线性**（1/z 压缩）：6m 和 24m 几乎同值；要用 `LinearEyeDepth`。
- **HLSL 隐式截断（float3 → float2）只是 warning 不是 error**，容易一路 Build 过去。
- **`#include` 行尾不能加分号**（预处理指令不是语句）。
- `/Library/` 等生成目录不入库（1.8 GB → 64 个源文件）。

---

## 八、在其他设备上怎么继续

```powershell
# 1. 拿代码（没有仓库时）
git clone git@github.com:ljc-cloud/GameProjects.git
cd GameProjects

# 已有仓库时
git pull
```

2. 用 **Unity 2022.3.62f3c1** 打开 `ShaderProject/`
   （`Library/` 未入库，首次打开会重新导入，等几分钟）
3. 打开场景 `Assets/Scenes/W01.unity`
4. 读本文件 + 路线图
5. 对 AI 助手说：**「读 README.md，我们继续」**

---

## 九、给接手的 AI 助手

**每次会话开始，按顺序做：**

1. 读本文件 + `ShaderProject/Docs/Shader自学路线图.md`
2. 读「学习方式约定」——那是硬约束
3. 看 `git status` / `git log -3`，确认是否有未提交的改动
4. 从「三、下一步」接着做，不要跳回已完成的内容重讲
5. 如用户说"继续"，直接进入下一步；如用户提问，先回答再推进

**进度更新时（强制）：**

- 完成某周/某个任务后：更新本文件第二部分的进度表 + 路线图对应 checkbox
- 更新「最近一次更新」日期
- `git add -A && git commit -m "feat(wXX): ..." && git push`
- 若用户还要求记录，可把截图放进 `ShaderProject/Docs/img/`
