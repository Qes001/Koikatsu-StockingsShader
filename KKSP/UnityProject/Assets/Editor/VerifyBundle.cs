using UnityEditor;
using UnityEngine;

public class VerifyBundle
{
    [MenuItem("KKSP/Verify Bundle")]
    public static void Verify()
    {
        string path = "E:/Dowond/007/KKSP/out/stockingspbr.unity3d";
        AssetBundle bundle = AssetBundle.LoadFromFile(path);
        if (bundle == null)
        {
            Debug.LogError("[KKSP] cannot load bundle");
            EditorApplication.Exit(1);
            return;
        }

        string[] assets = bundle.GetAllAssetNames();
        for (int i = 0; i < assets.Length; i++)
            Debug.Log("[KKSP] asset: " + assets[i]);

        Shader[] shaders = bundle.LoadAllAssets<Shader>();
        for (int i = 0; i < shaders.Length; i++)
            Debug.Log("[KKSP] shader name=" + shaders[i].name + " supported=" + shaders[i].isSupported);

        // 模拟 MaterialEditor 的加载方式: CommonLib.LoadAsset<Shader>(bundle, manifest 里的 Name)
        Shader byName = bundle.LoadAsset<Shader>("StockingsPBR");
        Debug.Log("[KKSP] LoadAsset<Shader>(\"StockingsPBR\") = " + (byName != null ? byName.name : "NULL"));

        Shader byName2 = bundle.LoadAsset<Shader>("StockingsFlat");
        Debug.Log("[KKSP] LoadAsset<Shader>(\"StockingsFlat\") = " + (byName2 != null ? byName2.name : "NULL") + " supported=" + (byName2 != null && byName2.isSupported));

        Shader byPath = bundle.LoadAsset<Shader>("assets/stockingspbr.shader");
        Debug.Log("[KKSP] LoadAsset<Shader>(path) = " + (byPath != null ? byPath.name : "NULL"));

        Material[] mats = bundle.LoadAllAssets<Material>();
        for (int i = 0; i < mats.Length; i++)
            Debug.Log("[KKSP] material: " + mats[i].name + " shader=" + (mats[i].shader != null ? mats[i].shader.name : "null"));

        bundle.Unload(true);
        EditorApplication.Exit(0);
    }
}
