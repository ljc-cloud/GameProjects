using System.IO;
using System.Text;
using UnityEditor;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

namespace ShaderStudy.EditorTools
{
    /// <summary>
    /// 阶段 0 的一键工具。只在编辑器里运行，不会进包体。
    ///
    /// 为什么用 SerializedObject 而不是 UniversalRenderPipelineAsset 的公开属性：
    /// Depth / Opaque 开关在 URP 里是 private 字段（m_RequireDepthTexture），
    /// 走 SerializedObject 的字段名改，和 Inspector 手点完全等价，也不受 API 版本变更影响。
    /// </summary>
    public static class ShaderStudySetup
    {
        private const string StudyRoot = "Assets/_Study";

        // ---------------------------------------------------------------
        // 1. 开启 Depth + Opaque
        // ---------------------------------------------------------------
        [MenuItem("Tools/Shader 学习/1 - 开启 Depth + Opaque Texture", false, 1)]
        public static void EnableDepthAndOpaque()
        {
            string[] guids = AssetDatabase.FindAssets("t:UniversalRenderPipelineAsset");
            var report = new StringBuilder();
            int changed = 0;

            foreach (string guid in guids)
            {
                string path = AssetDatabase.GUIDToAssetPath(guid);
                var asset = AssetDatabase.LoadAssetAtPath<UniversalRenderPipelineAsset>(path);
                if (asset == null) continue;

                var so = new SerializedObject(asset);
                SerializedProperty depth = so.FindProperty("m_RequireDepthTexture");
                SerializedProperty opaque = so.FindProperty("m_RequireOpaqueTexture");

                if (depth == null || opaque == null)
                {
                    report.AppendLine("  [跳过] " + path + "：找不到 m_RequireDepthTexture / m_RequireOpaqueTexture");
                    continue;
                }

                bool depthWas = depth.boolValue;
                bool opaqueWas = opaque.boolValue;

                depth.boolValue = true;
                opaque.boolValue = true;
                so.ApplyModifiedProperties();

                if (!depthWas || !opaqueWas) changed++;
                report.AppendLine("  " + path);
                report.AppendLine("      Depth  " + OnOff(depthWas) + " -> ON");
                report.AppendLine("      Opaque " + OnOff(opaqueWas) + " -> ON");
            }

            AssetDatabase.SaveAssets();
            Debug.Log("[ShaderStudy] 扫描 " + guids.Length + " 个 URP 资产，改动 " + changed + " 个：\n" + report);
        }

        // ---------------------------------------------------------------
        // 2. 打印当前渲染配置（确认改的是"正在生效"的那个）
        // ---------------------------------------------------------------
        [MenuItem("Tools/Shader 学习/2 - 打印当前渲染配置", false, 2)]
        public static void PrintDiagnostics()
        {
            int q = QualitySettings.GetQualityLevel();
            var asset = GraphicsSettings.currentRenderPipeline as UniversalRenderPipelineAsset;
            var sb = new StringBuilder();

            sb.AppendLine("[ShaderStudy] 渲染配置诊断");
            sb.AppendLine("  质量等级      : " + QualitySettings.names[q] + "  (index " + q + ")");
            sb.AppendLine("  色彩空间      : " + PlayerSettings.colorSpace + "  (要 Linear)");
            sb.AppendLine("  当前 URP 资产 : " +
                          (asset != null ? AssetDatabase.GetAssetPath(asset) : "未分配（Built-in 管线）"));

            if (asset != null)
            {
                var so = new SerializedObject(asset);
                SerializedProperty depth = so.FindProperty("m_RequireDepthTexture");
                SerializedProperty opaque = so.FindProperty("m_RequireOpaqueTexture");
                SerializedProperty down = so.FindProperty("m_OpaqueDownsampling");
                SerializedProperty srp = so.FindProperty("m_UseSRPBatcher");
                SerializedProperty hdr = so.FindProperty("m_SupportsHDR");

                sb.AppendLine("  Depth Texture : " + (depth != null && depth.boolValue ? "ON" : "OFF"));
                sb.AppendLine("  Opaque Texture: " + (opaque != null && opaque.boolValue ? "ON" : "OFF") +
                              "  (Downsampling index " + (down != null ? down.intValue.ToString() : "?") + ")");
                sb.AppendLine("  SRP Batcher   : " + (srp != null && srp.boolValue ? "ON" : "OFF"));
                sb.AppendLine("  HDR           : " + (hdr != null && hdr.boolValue ? "ON" : "OFF"));
            }

            Debug.Log(sb.ToString());
        }

        // ---------------------------------------------------------------
        // 3. 建学习目录骨架
        // ---------------------------------------------------------------
        [MenuItem("Tools/Shader 学习/3 - 创建学习目录骨架", false, 3)]
        public static void CreateStudyFolders()
        {
            string[] folders =
            {
                StudyRoot,
                StudyRoot + "/W00_Setup",
                StudyRoot + "/W01_Coordinate",
                StudyRoot + "/W02_Lighting",
                StudyRoot + "/W03_Texture",
                StudyRoot + "/W04_GraphBasic",
                StudyRoot + "/W05_Toon",
                StudyRoot + "/W06_VertexAnim",
                StudyRoot + "/W07_HLSLSkeleton",
                StudyRoot + "/W08_URPLighting",
                StudyRoot + "/W09_Transparent",
                StudyRoot + "/W10_Dissolve",
                StudyRoot + "/W11_ScreenSpace",
                StudyRoot + "/W12_PostProcess",
                StudyRoot + "/W13_Performance",
                "Assets/_Showcase",
            };

            foreach (string folder in folders) EnsureFolder(folder);

            AssetDatabase.Refresh();
            Debug.Log("[ShaderStudy] 目录骨架已就绪（" + folders.Length + " 个）");
        }

        // ---------------------------------------------------------------
        // 4. 开关 Renderer Feature（当前工程里只有 SSAO 一个）
        //    SSAO 用 Depth Normals 模式，会把深度来源从 CopyDepth 换成
        //    DepthNormalPrepass。学习期关掉它，路径就和大多数教程一致了。
        // ---------------------------------------------------------------
        [MenuItem("Tools/Shader 学习/4 - 开关 SSAO 渲染特性", false, 4)]
        public static void ToggleRendererFeatures()
        {
            string[] guids = AssetDatabase.FindAssets("t:UniversalRendererData");
            var report = new StringBuilder();

            foreach (string guid in guids)
            {
                string path = AssetDatabase.GUIDToAssetPath(guid);
                var data = AssetDatabase.LoadAssetAtPath<UniversalRendererData>(path);
                if (data == null) continue;

                var so = new SerializedObject(data);
                SerializedProperty features = so.FindProperty("m_RendererFeatures");
                if (features == null || features.arraySize == 0) continue;

                report.AppendLine("  " + path);

                for (int i = 0; i < features.arraySize; i++)
                {
                    var feature = features.GetArrayElementAtIndex(i).objectReferenceValue as ScriptableRendererFeature;
                    if (feature == null) continue;

                    var featureSo = new SerializedObject(feature);
                    SerializedProperty active = featureSo.FindProperty("m_Active");
                    if (active == null) continue;

                    bool was = active.boolValue;
                    active.boolValue = !was;
                    featureSo.ApplyModifiedProperties();

                    report.AppendLine("      " + feature.name + "  Active " + OnOff(was) + " -> " + OnOff(!was));
                }
            }

            AssetDatabase.SaveAssets();
            if (report.Length == 0)
                Debug.Log("[ShaderStudy] 没找到任何 Renderer Feature（可能本来就没挂）");
            else
                Debug.Log("[ShaderStudy] Renderer Feature 开关已翻转：\n" + report);
        }

        // ---------------------------------------------------------------
        // 5. 生成 W1 用的 3x3 方块阵列
        //    9 个方块共用同一个材质，但世界坐标不同 —— 用来对比
        //    "模型空间 9 个一样" vs "世界空间 9 个各不相同"
        // ---------------------------------------------------------------
        [MenuItem("Tools/Shader 学习/5 - 生成 3x3 测试方块阵列", false, 5)]
        public static void CreateTestGrid()
        {
            var shader = Shader.Find("Study/W01_SpaceModes");
            if (shader == null)
            {
                Debug.LogError("[ShaderStudy] 找不到 Shader 'Study/W01_SpaceModes'，等 Unity 编译完再试");
                return;
            }

            const string matPath = "Assets/_Study/W01_Coordinate/W01_SpaceModes.mat";
            var mat = AssetDatabase.LoadAssetAtPath<Material>(matPath);
            if (mat == null)
            {
                mat = new Material(shader);
                AssetDatabase.CreateAsset(mat, matPath);
                AssetDatabase.SaveAssets();
            }

            var root = new GameObject("W01_Grid");
            Undo.RegisterCreatedObjectUndo(root, "Create W01 Grid");

            for (int x = -1; x <= 1; x++)
            {
                for (int y = -1; y <= 1; y++)
                {
                    GameObject go = GameObject.CreatePrimitive(PrimitiveType.Cube);
                    go.name = "Grid_" + (x + 1) + "_" + (y + 1);
                    go.transform.SetParent(root.transform);
                    go.transform.position = new Vector3(x * 2f, y * 2f, 0f);
                    go.GetComponent<MeshRenderer>().sharedMaterial = mat;
                    Undo.RegisterCreatedObjectUndo(go, "Create W01 Grid");
                }
            }

            Debug.Log("[ShaderStudy] 3x3 阵列已生成（z = 0，间距 2），材质：" + matPath +
                      "\n相机在 (0,1,-10)，正好能看到整块阵列。");
        }

        // ---------------------------------------------------------------
        private static void EnsureFolder(string path)
        {
            if (AssetDatabase.IsValidFolder(path)) return;

            string parent = Path.GetDirectoryName(path);
            string leaf = Path.GetFileName(path);
            if (string.IsNullOrEmpty(parent) || string.IsNullOrEmpty(leaf)) return;

            parent = parent.Replace('\\', '/');
            if (!AssetDatabase.IsValidFolder(parent)) EnsureFolder(parent);

            AssetDatabase.CreateFolder(parent, leaf);
        }

        private static string OnOff(bool v)
        {
            return v ? "ON" : "OFF";
        }
    }
}
