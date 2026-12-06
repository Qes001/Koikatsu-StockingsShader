using System.IO;
using UnityEditor;
using UnityEngine;

public class PreviewRender
{
    static Texture2D _bump;

    [MenuItem("KKSP/Render Preview")]
    public static void Render()
    {
        RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Flat;
        RenderSettings.ambientLight = new Color(0.16f, 0.16f, 0.18f);

        Shader pbr = AssetDatabase.LoadAssetAtPath<Shader>("Assets/StockingsPBR.shader");
        Shader flat = AssetDatabase.LoadAssetAtPath<Shader>("Assets/StockingsFlat.shader");
        _bump = MakeNormalMap();

        Texture2D lace = MakeLaceTexture();

        RenderPair(pbr, null, "E:/Dowond/007/KKSP/preview_pbr.png", null, lace);
        RenderPair(pbr, _bump, "E:/Dowond/007/KKSP/preview_pbr_bump.png", null, lace);
        RenderPair(flat, _bump, "E:/Dowond/007/KKSP/preview_flat_bump.png", null, lace);
        RenderPair(pbr, _bump, "E:/Dowond/007/KKSP/preview_alpha50.png", 0.5f, lace);
        RenderPairColorAlpha(pbr, _bump, "E:/Dowond/007/KKSP/preview_colora25.png", 0.25f, lace);
        RenderMatCap(pbr, _bump, "E:/Dowond/007/KKSP/preview_matcap.png", lace);

        Debug.Log("[KKSP] preview written");
        EditorApplication.Exit(0);
    }

    static void RenderPairColorAlpha(Shader shader, Texture2D bump, string outPath, float colorAlpha, Texture2D albedo)
    {
        Material sockMat = new Material(shader);
        sockMat.SetFloat("_Anisotropy", 1.0f);
        if (bump != null) sockMat.SetTexture("_BumpMap", bump);
        if (albedo != null) sockMat.SetTexture("_MainTex", albedo);
        sockMat.SetColor("_Color", new Color(1f, 1f, 1f, colorAlpha));

        RenderScene(sockMat, outPath);
        Object.DestroyImmediate(sockMat);
    }

    static void RenderMatCap(Shader shader, Texture2D bump, string outPath, Texture2D albedo)
    {
        Material sockMat = new Material(shader);
        sockMat.SetFloat("_Anisotropy", 1.0f);
        sockMat.SetTexture("_BumpMap", bump);
        sockMat.SetTexture("_MainTex", albedo);
        sockMat.SetTexture("_MatCap", MakeMatCapTexture());
        sockMat.SetFloat("_MatCapStrength", 0.8f);
        sockMat.SetFloat("_MatCapSize", 1.0f);

        RenderScene(sockMat, outPath);
        Object.DestroyImmediate(sockMat);
    }

    static Texture2D MakeMatCapTexture()
    {
        int n = 256;
        Texture2D tex = new Texture2D(n, n, TextureFormat.RGBA32, true);
        for (int y = 0; y < n; y++)
        {
            for (int x = 0; x < n; x++)
            {
                float u = (float)x / n * 2f - 1f;
                float v = (float)y / n * 2f - 1f;
                float r2 = u * u + v * v;
                float ring = Mathf.Exp(-r2 * 6f) * 0.8f + Mathf.Exp(-(r2 - 0.55f) * (r2 - 0.55f) * 40f) * 0.5f;
                float v2 = Mathf.Clamp01(ring);
                tex.SetPixel(x, y, new Color(v2 * 0.9f, v2 * 0.95f, v2, 1f));
            }
        }
        tex.Apply();
        return tex;
    }

    static void RenderPair(Shader shader, Texture2D bump, string outPath, float? alpha, Texture2D albedo)
    {
        Material sockMat = new Material(shader);
        sockMat.SetFloat("_Anisotropy", 1.0f);
        if (albedo != null)
            sockMat.SetTexture("_MainTex", albedo);
        if (bump != null)
            sockMat.SetTexture("_BumpMap", bump);
        if (alpha.HasValue)
            sockMat.SetFloat("_Alpha", alpha.Value);

        RenderScene(sockMat, outPath);
        Object.DestroyImmediate(sockMat);
    }

    static void RenderScene(Material sockMat, string outPath)
    {
        Material skinMat = new Material(Shader.Find("Unlit/Color"));
        skinMat.SetColor("_Color", new Color(0.95f, 0.79f, 0.73f));

        GameObject skin = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        skin.transform.localScale = new Vector3(1.4f, 3f, 1.4f);
        skin.GetComponent<Renderer>().sharedMaterial = skinMat;

        GameObject sock = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        sock.transform.localScale = new Vector3(1.5f, 3f, 1.5f);
        sock.GetComponent<Renderer>().sharedMaterial = sockMat;

        GameObject lightGO = new GameObject("Sun");
        Light light = lightGO.AddComponent<Light>();
        light.type = LightType.Directional;
        light.intensity = 1.4f;
        light.color = new Color(1f, 0.97f, 0.94f);
        lightGO.transform.rotation = Quaternion.Euler(35, -40, 0);

        GameObject camGO = new GameObject("Cam");
        Camera cam = camGO.AddComponent<Camera>();
        cam.clearFlags = CameraClearFlags.SolidColor;
        cam.backgroundColor = new Color(0.86f, 0.86f, 0.87f);
        cam.fieldOfView = 35;
        camGO.transform.position = new Vector3(0, 0, -8f);
        camGO.transform.LookAt(new Vector3(0, 0.2f, 0));

        RenderTexture rt = new RenderTexture(512, 512, 24, RenderTextureFormat.ARGB32);
        cam.targetTexture = rt;
        cam.Render();

        RenderTexture.active = rt;
        Texture2D tex = new Texture2D(512, 512, TextureFormat.RGB24, false);
        tex.ReadPixels(new Rect(0, 0, 512, 512), 0, 0);
        tex.Apply();
        RenderTexture.active = null;

        File.WriteAllBytes(outPath, tex.EncodeToPNG());

        Object.DestroyImmediate(sock);
        Object.DestroyImmediate(skin);
        Object.DestroyImmediate(camGO);
        Object.DestroyImmediate(lightGO);
        Object.DestroyImmediate(skinMat);
    }

    // 模拟黑色蕾丝: 深灰底 + 斜向纹路 + 少量镂空(alpha=0)
    static Texture2D MakeLaceTexture()
    {
        int n = 256;
        Texture2D tex = new Texture2D(n, n, TextureFormat.RGBA32, true);
        for (int y = 0; y < n; y++)
        {
            for (int x = 0; x < n; x++)
            {
                bool line = ((x + y) % 16) < 3;
                bool hole = ((x / 32) % 2 == 0) && ((y / 32) % 2 == 0) && (((x % 32) < 6) || ((y % 32) < 6));
                float v = line ? 0.28f : 0.075f;
                float a = hole ? 0f : 1f;
                tex.SetPixel(x, y, new Color(v, v, v * 1.05f, a));
            }
        }
        tex.Apply();
        return tex;
    }

    // DXT5nm 布局: x -> A, y -> G
    static Texture2D MakeNormalMap()
    {
        int n = 256;
        Texture2D tex = new Texture2D(n, n, TextureFormat.RGBA32, true);
        for (int y = 0; y < n; y++)
        {
            for (int x = 0; x < n; x++)
            {
                float u = (float)x / n * 90f;
                float v = (float)y / n * 90f;
                float dx = Mathf.Sin(u) * 0.08f;
                float dy = Mathf.Sin(v) * 0.08f;
                Vector3 nrm = new Vector3(dx, dy, 1f).normalized;
                tex.SetPixel(x, y, new Color(0.5f, nrm.y * 0.5f + 0.5f, 0.5f, nrm.x * 0.5f + 0.5f));
            }
        }
        tex.Apply();
        return tex;
    }
}
