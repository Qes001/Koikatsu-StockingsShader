using System.IO;
using UnityEditor;
using UnityEngine;

/// <summary>
/// KKS (Koikatsu Sunshine, Unity 2019.4.9f1) 版打包脚本。
/// 命令行:
///   Unity.exe -quit -batchmode -nographics -projectPath &lt;工程&gt; -executeMethod BuildBundle.Build -logFile -
/// 产物: KKSP_KKS/out/stockingspbr.unity3d
/// </summary>
public class BuildBundle
{
    const string OutDir = "E:/Dowond/007/KKSP_KKS/out";
    const string ShaderPBR = "Assets/StockingsPBR.shader";
    const string ShaderFlat = "Assets/StockingsFlat.shader";
    const string MatPBR = "Assets/StockingsPBR.mat";
    const string MatFlat = "Assets/StockingsFlat.mat";
    const string BundleName = "stockingspbr.unity3d";

    [MenuItem("KKSP/Build Shader Bundle (KKS)")]
    public static void Build()
    {
        AssetDatabase.Refresh(ImportAssetOptions.ForceSynchronousImport);

        Shader shaderPBR = AssetDatabase.LoadAssetAtPath<Shader>(ShaderPBR);
        Shader shaderFlat = AssetDatabase.LoadAssetAtPath<Shader>(ShaderFlat);
        if (shaderPBR == null || shaderFlat == null)
        {
            Debug.LogError("[KKSP-KKS] shader missing: " + ShaderPBR + " / " + ShaderFlat);
            EditorApplication.Exit(1);
            return;
        }

        EnsureAlwaysIncluded(shaderPBR);
        EnsureAlwaysIncluded(shaderFlat);

        EnsureMaterial(MatPBR, shaderPBR, "StockingsPBR");
        EnsureMaterial(MatFlat, shaderFlat, "StockingsFlat");

        if (!Directory.Exists(OutDir))
            Directory.CreateDirectory(OutDir);

        AssetBundleBuild build = new AssetBundleBuild();
        build.assetBundleName = BundleName;
        build.assetNames = new string[] { ShaderPBR, ShaderFlat, MatPBR, MatFlat };

        AssetBundleManifest manifest = BuildPipeline.BuildAssetBundles(
            OutDir,
            new AssetBundleBuild[] { build },
            BuildAssetBundleOptions.ChunkBasedCompression,
            BuildTarget.StandaloneWindows64);

        if (manifest == null)
        {
            Debug.LogError("[KKSP-KKS] build failed");
            EditorApplication.Exit(2);
            return;
        }

        string built = OutDir + "/" + BundleName;
        Debug.Log("[KKSP-KKS] built " + built + " (" + new FileInfo(built).Length + " bytes)");

        int code = Verify(built);
        AssetDatabase.Refresh();
        EditorApplication.Exit(code);
    }

    /// <summary>回读 bundle，模拟 MaterialEditor 的 LoadAsset&lt;Shader&gt;(bundle, name) 方式</summary>
    static int Verify(string path)
    {
        AssetBundle bundle = AssetBundle.LoadFromFile(path);
        if (bundle == null)
        {
            Debug.LogError("[KKSP-KKS] cannot reopen bundle: " + path);
            return 3;
        }

        int fail = 0;
        string[] names = { "StockingsPBR", "StockingsFlat" };
        for (int i = 0; i < names.Length; i++)
        {
            Shader sh = bundle.LoadAsset<Shader>(names[i]);
            if (sh == null)
            {
                Debug.LogError("[KKSP-KKS] shader not found by name: " + names[i]);
                fail = 4;
                continue;
            }
            Debug.Log("[KKSP-KKS] shader name=" + sh.name + " supported=" + sh.isSupported);
            if (!sh.isSupported)
            {
                Debug.LogError("[KKSP-KKS] shader compiled with errors: " + names[i]);
                fail = 5;
            }
        }

        Material[] mats = bundle.LoadAllAssets<Material>();
        for (int i = 0; i < mats.Length; i++)
            Debug.Log("[KKSP-KKS] material: " + mats[i].name + " shader=" + (mats[i].shader != null ? mats[i].shader.name : "null"));

        bundle.Unload(true);
        return fail;
    }

    static void EnsureMaterial(string matPath, Shader shader, string matName)
    {
        Material mat = AssetDatabase.LoadAssetAtPath<Material>(matPath);
        if (mat == null)
        {
            mat = new Material(shader);
            mat.name = matName;
            AssetDatabase.CreateAsset(mat, matPath);
            AssetDatabase.SaveAssets();
        }
        else if (mat.shader != shader)
        {
            mat.shader = shader;
            EditorUtility.SetDirty(mat);
        }
    }

    /// <summary>加入 Always Included Shaders, 防止 shader 变体被裁剪导致进游戏变粉</summary>
    static void EnsureAlwaysIncluded(Shader shader)
    {
        Object[] settings = AssetDatabase.LoadAllAssetsAtPath("ProjectSettings/GraphicsSettings.asset");
        if (settings == null || settings.Length == 0)
        {
            Debug.LogWarning("[KKSP-KKS] GraphicsSettings.asset not found, skip always-included");
            return;
        }

        SerializedObject so = new SerializedObject(settings[0]);
        SerializedProperty list = so.FindProperty("m_AlwaysIncludedShaders");
        if (list == null)
        {
            Debug.LogWarning("[KKSP-KKS] no m_AlwaysIncludedShaders, skip");
            return;
        }

        for (int i = 0; i < list.arraySize; i++)
        {
            if (list.GetArrayElementAtIndex(i).objectReferenceValue == shader)
                return;
        }

        list.InsertArrayElementAtIndex(list.arraySize);
        list.GetArrayElementAtIndex(list.arraySize - 1).objectReferenceValue = shader;
        so.ApplyModifiedProperties();
        AssetDatabase.SaveAssets();
        Debug.Log("[KKSP-KKS] always-include added: " + shader.name);
    }
}
