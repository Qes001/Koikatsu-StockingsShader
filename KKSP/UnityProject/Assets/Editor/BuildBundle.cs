using System.IO;
using UnityEditor;
using UnityEngine;

public class BuildBundle
{
    const string OutDir = "E:/Dowond/007/KKSP/out";
    const string ShaderPBR = "Assets/StockingsPBR.shader";
    const string ShaderFlat = "Assets/StockingsFlat.shader";
    const string MatPBR = "Assets/StockingsPBR.mat";
    const string MatFlat = "Assets/StockingsFlat.mat";
    const string BundleName = "stockingspbr.unity3d";

    [MenuItem("KKSP/Build Shader Bundle")]
    public static void Build()
    {
        AssetDatabase.Refresh(ImportAssetOptions.ForceSynchronousImport);

        Shader shaderPBR = AssetDatabase.LoadAssetAtPath<Shader>(ShaderPBR);
        Shader shaderFlat = AssetDatabase.LoadAssetAtPath<Shader>(ShaderFlat);
        if (shaderPBR == null || shaderFlat == null)
        {
            Debug.LogError("[KKSP] shader missing: " + ShaderPBR + " / " + ShaderFlat);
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
            Debug.LogError("[KKSP] build failed");
            EditorApplication.Exit(2);
            return;
        }

        Debug.Log("[KKSP] built " + OutDir + "/" + BundleName);
        EditorApplication.Exit(0);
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
            Debug.LogWarning("[KKSP] GraphicsSettings.asset not found, skip always-included");
            return;
        }

        SerializedObject so = new SerializedObject(settings[0]);
        SerializedProperty list = so.FindProperty("m_AlwaysIncludedShaders");
        if (list == null)
        {
            Debug.LogWarning("[KKSP] no m_AlwaysIncludedShaders, skip");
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
        Debug.Log("[KKSP] always-include added: " + shader.name);
    }
}
