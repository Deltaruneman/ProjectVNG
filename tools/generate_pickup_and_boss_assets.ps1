param()
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$fxRoot = Join-Path $root 'assets\effects\pixelfx'
$uiRoot = Join-Path $root 'assets\ui\arcana'

$code = @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Text;

public static class PickupAndBossAssetGen {
    private static readonly float[] BAYER = {
        0.5f/16f,  8.5f/16f,  2.5f/16f, 10.5f/16f,
       12.5f/16f,  4.5f/16f, 14.5f/16f,  6.5f/16f,
        3.5f/16f, 11.5f/16f,  1.5f/16f,  9.5f/16f,
       15.5f/16f,  7.5f/16f, 13.5f/16f,  5.5f/16f
    };

    private struct RGBA {
        public float R, G, B, A;
        public RGBA(float r, float g, float b, float a) { R = r; G = g; B = b; A = a; }
    }

    private static RGBA Hex(string h, float a = 1f) {
        if (h.StartsWith("#")) h = h.Substring(1);
        int r = Convert.ToInt32(h.Substring(0, 2), 16);
        int g = Convert.ToInt32(h.Substring(2, 2), 16);
        int b = Convert.ToInt32(h.Substring(4, 2), 16);
        return new RGBA(r / 255f, g / 255f, b / 255f, a);
    }

    private static float Bayer(int x, int y) { return BAYER[((y & 3) << 2) | (x & 3)]; }
    private static float Clamp01(float v) { return v < 0f ? 0f : (v > 1f ? 1f : v); }
    private static float Smoothstep(float e0, float e1, float x) {
        float t = Clamp01((x - e0) / (e1 - e0));
        return t * t * (3f - 2f * t);
    }
    private static RGBA Lerp(RGBA a, RGBA b, float t) {
        t = Clamp01(t);
        return new RGBA(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t, a.A + (b.A - a.A) * t);
    }

    private class PixelBuf {
        public int W, H;
        public float[] R, G, B, A;
        public PixelBuf(int w, int h) {
            W = w; H = h;
            R = new float[w * h]; G = new float[w * h]; B = new float[w * h]; A = new float[w * h];
        }

        public void Blend(int x, int y, RGBA c, float alphaScale = 1f) {
            if (x < 0 || y < 0 || x >= W || y >= H) return;
            float sa = Clamp01(c.A * alphaScale);
            if (sa <= 0.001f) return;
            int i = y * W + x;
            float da = A[i];
            float outA = sa + da * (1f - sa);
            if (outA <= 0.0001f) return;
            R[i] = (c.R * sa + R[i] * da * (1f - sa)) / outA;
            G[i] = (c.G * sa + G[i] * da * (1f - sa)) / outA;
            B[i] = (c.B * sa + B[i] * da * (1f - sa)) / outA;
            A[i] = outA;
        }

        public void AddGlow(int x, int y, RGBA c, float intensity) {
            if (x < 0 || y < 0 || x >= W || y >= H) return;
            float sa = Clamp01(intensity);
            if (sa <= 0.001f) return;
            int i = y * W + x;
            float curA = A[i];
            float newA = Clamp01(curA + sa * (1f - curA * 0.45f));
            R[i] = Clamp01(R[i] * curA + c.R * sa) / Math.Max(newA, 0.001f);
            G[i] = Clamp01(G[i] * curA + c.G * sa) / Math.Max(newA, 0.001f);
            B[i] = Clamp01(B[i] * curA + c.B * sa) / Math.Max(newA, 0.001f);
            A[i] = newA;
        }

        public void SoftGlow(float cx, float cy, float radius, RGBA c, float peakAlpha) {
            int x0 = Math.Max(0, (int)Math.Floor(cx - radius));
            int y0 = Math.Max(0, (int)Math.Floor(cy - radius));
            int x1 = Math.Min(W - 1, (int)Math.Ceiling(cx + radius));
            int y1 = Math.Min(H - 1, (int)Math.Ceiling(cy + radius));
            for (int y = y0; y <= y1; y++) {
                for (int x = x0; x <= x1; x++) {
                    float d = (float)Math.Sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy)) / radius;
                    if (d >= 1f) continue;
                    float falloff = (1f - d) * (1f - d);
                    float a = peakAlpha * falloff;
                    if (a > 0.015f) AddGlow(x, y, c, a);
                }
            }
        }

        public void Disc(float cx, float cy, float r, RGBA c, float alpha = 1f) {
            int x0 = Math.Max(0, (int)Math.Floor(cx - r));
            int y0 = Math.Max(0, (int)Math.Floor(cy - r));
            int x1 = Math.Min(W - 1, (int)Math.Ceiling(cx + r));
            int y1 = Math.Min(H - 1, (int)Math.Ceiling(cy + r));
            for (int y = y0; y <= y1; y++)
                for (int x = x0; x <= x1; x++)
                    if ((x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r)
                        Blend(x, y, c, alpha);
        }

        public void Line(float x0, float y0, float x1, float y1, RGBA c, float alpha = 1f, float thickness = 1f) {
            int steps = Math.Max(1, (int)Math.Ceiling(Math.Max(Math.Abs(x1 - x0), Math.Abs(y1 - y0)) * 1.6f));
            for (int s = 0; s <= steps; s++) {
                float t = (float)s / steps;
                float px = x0 + (x1 - x0) * t;
                float py = y0 + (y1 - y0) * t;
                if (thickness <= 1.05f) Blend((int)Math.Round(px), (int)Math.Round(py), c, alpha);
                else Disc(px, py, thickness * 0.5f, c, alpha);
            }
        }

        public void Sparkle4(float cx, float cy, int arm, RGBA core, RGBA rim, float alpha = 1f) {
            int x = (int)Math.Round(cx), y = (int)Math.Round(cy);
            Blend(x, y, core, alpha);
            for (int k = 1; k <= arm; k++) {
                float a = alpha * (1f - (float)k / (arm + 1.2f));
                RGBA col = k == 1 ? core : rim;
                Blend(x + k, y, col, a); Blend(x - k, y, col, a);
                Blend(x, y + k, col, a); Blend(x, y - k, col, a);
            }
            if (arm >= 2) {
                Blend(x + 1, y + 1, rim, alpha * 0.45f);
                Blend(x - 1, y + 1, rim, alpha * 0.45f);
                Blend(x + 1, y - 1, rim, alpha * 0.45f);
                Blend(x - 1, y - 1, rim, alpha * 0.45f);
            }
        }

        public void Triangle(float x0, float y0, float x1, float y1, float x2, float y2, RGBA c, float alpha = 1f) {
            int minX = Math.Max(0, (int)Math.Floor(Math.Min(x0, Math.Min(x1, x2))));
            int maxX = Math.Min(W - 1, (int)Math.Ceiling(Math.Max(x0, Math.Max(x1, x2))));
            int minY = Math.Max(0, (int)Math.Floor(Math.Min(y0, Math.Min(y1, y2))));
            int maxY = Math.Min(H - 1, (int)Math.Ceiling(Math.Max(y0, Math.Max(y1, y2))));
            float denom = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2);
            if (Math.Abs(denom) < 0.0001f) return;
            for (int y = minY; y <= maxY; y++) {
                for (int x = minX; x <= maxX; x++) {
                    float a = ((y1 - y2) * (x - x2) + (x2 - x1) * (y - y2)) / denom;
                    float b = ((y2 - y0) * (x - x2) + (x0 - x2) * (y - y2)) / denom;
                    float g = 1f - a - b;
                    if (a >= 0f && b >= 0f && g >= 0f) Blend(x, y, c, alpha);
                }
            }
        }

        public void CopyToBitmap(Bitmap bmp, int ox, int oy) {
            for (int y = 0; y < H; y++) {
                for (int x = 0; x < W; x++) {
                    int i = y * W + x;
                    int a = (int)Math.Round(Clamp01(A[i]) * 255f);
                    if (a <= 0) continue;
                    bmp.SetPixel(ox + x, oy + y, Color.FromArgb(a,
                        (int)Math.Round(Clamp01(R[i]) * 255f),
                        (int)Math.Round(Clamp01(G[i]) * 255f),
                        (int)Math.Round(Clamp01(B[i]) * 255f)));
                }
            }
        }
    }

    private static void SaveSheetAndMeta(string outDir, string name, string fxId, string displayName, List<PixelBuf> frames, int fps, bool loop, int pivotX, int pivotY) {
        Directory.CreateDirectory(outDir);
        int n = frames.Count;
        int w = frames[0].W, h = frames[0].H;
        int cols = Math.Min(n, Math.Max(1, (int)Math.Ceiling(Math.Sqrt((double)(n * h) / w))));
        int rows = (int)Math.Ceiling((double)n / cols);

        using (Bitmap sheet = new Bitmap(cols * w, rows * h, PixelFormat.Format32bppArgb)) {
            for (int i = 0; i < n; i++) frames[i].CopyToBitmap(sheet, (i % cols) * w, (i / cols) * h);
            sheet.Save(Path.Combine(outDir, name + ".png"), ImageFormat.Png);
        }

        int previewCount = Math.Min(n, 12);
        int pCols = Math.Min(previewCount, 4);
        int pRows = (int)Math.Ceiling((double)previewCount / pCols);
        int pad = 4;
        using (Bitmap contact = new Bitmap(pad + pCols * (w + pad), pad + pRows * (h + pad), PixelFormat.Format32bppArgb)) {
            using (Graphics g = Graphics.FromImage(contact)) g.Clear(Color.FromArgb(255, 16, 18, 28));
            for (int k = 0; k < previewCount; k++) {
                int fi = previewCount == 1 ? 0 : (int)Math.Round((double)k * (n - 1) / (previewCount - 1));
                int px = pad + (k % pCols) * (w + pad);
                int py = pad + (k / pCols) * (h + pad);
                PixelBuf f = frames[fi];
                for (int y = 0; y < h; y++) {
                    for (int x = 0; x < w; x++) {
                        int idx = y * w + x;
                        float a = Clamp01(f.A[idx]);
                        int r = (int)Math.Round((f.R[idx] * a + 0.08f * (1f - a)) * 255f);
                        int gr = (int)Math.Round((f.G[idx] * a + 0.09f * (1f - a)) * 255f);
                        int b = (int)Math.Round((f.B[idx] * a + 0.14f * (1f - a)) * 255f);
                        contact.SetPixel(px + x, py + y, Color.FromArgb(255, Math.Min(255, r), Math.Min(255, gr), Math.Min(255, b)));
                    }
                }
            }
            contact.Save(Path.Combine(outDir, "contact.png"), ImageFormat.Png);
        }

        int durMs = (int)Math.Round(1000.0 / fps);
        var sb = new StringBuilder();
        sb.AppendLine("{");
        sb.AppendLine("  \"frames\": [");
        for (int i = 0; i < n; i++) {
            int cx = (i % cols) * w, cy = (i / cols) * h;
            sb.AppendFormat("    {{ \"filename\": \"{0} {1}\", \"frame\": {{ \"x\": {2}, \"y\": {3}, \"w\": {4}, \"h\": {5} }}, \"rotated\": false, \"trimmed\": false, \"spriteSourceSize\": {{ \"x\": 0, \"y\": 0, \"w\": {4}, \"h\": {5} }}, \"sourceSize\": {{ \"w\": {4}, \"h\": {5} }}, \"duration\": {6} }}{7}\n",
                name, i, cx, cy, w, h, durMs, i < n - 1 ? "," : "");
        }
        sb.AppendLine("  ],");
        sb.AppendLine("  \"meta\": {");
        sb.AppendLine("    \"app\": \"ProjectVNG PickupAndBossAssetGen\",");
        sb.AppendLine("    \"version\": \"1\",");
        sb.AppendFormat("    \"image\": \"{0}.png\",\n", name);
        sb.AppendLine("    \"format\": \"RGBA8888\",");
        sb.AppendFormat("    \"size\": {{ \"w\": {0}, \"h\": {1} }},\n", cols * w, rows * h);
        sb.AppendLine("    \"scale\": \"1\",");
        sb.AppendFormat("    \"frameTags\": [{{ \"name\": \"{0}\", \"from\": 0, \"to\": {1}, \"direction\": \"forward\" }}],\n", name, n - 1);
        sb.AppendFormat("    \"pixelfx\": {{ \"id\": \"{0}\", \"name\": \"{1}\", \"fps\": {2}, \"loop\": {3}, \"frames\": {4}, \"frameSize\": [{5}, {6}], \"pivot\": [{7}, {8}], \"columns\": {9} }}\n",
            fxId, displayName, fps, loop ? "true" : "false", n, w, h, pivotX, pivotY, cols);
        sb.AppendLine("  }");
        sb.AppendLine("}");
        File.WriteAllText(Path.Combine(outDir, name + ".json"), sb.ToString(), new UTF8Encoding(false));
    }

    private static void SaveScaledIcon(string outPath, PixelBuf p, int scale) {
        Directory.CreateDirectory(Path.GetDirectoryName(outPath));
        using (Bitmap bmp = new Bitmap(p.W * scale, p.H * scale, PixelFormat.Format32bppArgb)) {
            for (int y = 0; y < p.H; y++) {
                for (int x = 0; x < p.W; x++) {
                    int idx = y * p.W + x;
                    int a = (int)Math.Round(Clamp01(p.A[idx]) * 255f);
                    if (a <= 0) continue;
                    Color c = Color.FromArgb(a,
                        (int)Math.Round(Clamp01(p.R[idx]) * 255f),
                        (int)Math.Round(Clamp01(p.G[idx]) * 255f),
                        (int)Math.Round(Clamp01(p.B[idx]) * 255f));
                    for (int sy = 0; sy < scale; sy++)
                        for (int sx = 0; sx < scale; sx++)
                            bmp.SetPixel(x * scale + sx, y * scale + sy, c);
                }
            }
            bmp.Save(outPath, ImageFormat.Png);
        }
    }

    // 1. Spinning Gold Coin Pickup (48x48, 16f loop @ 16fps) + 64x64 HUD Icon
    public static void GenerateGoldCoin(string fxRoot, string uiRoot) {
        int W = 48, H = 48, N = 16;
        RGBA cOut   = Hex("#3a1e08");
        RGBA cDeep  = Hex("#8c4d10");
        RGBA cRim   = Hex("#c97d1a");
        RGBA cGold  = Hex("#f5bc38");
        RGBA cHi    = Hex("#ffe87a");
        RGBA cWhite = Hex("#fffdf0");
        RGBA cGlow  = Hex("#ffcb47");

        var frames = new List<PixelBuf>();
        for (int fi = 0; fi < N; fi++) {
            float u = (float)fi / N;
            float angle = u * (float)(Math.PI * 2.0);
            float cosA = (float)Math.Cos(angle);
            float faceScale = Math.Max(0.14f, Math.Abs(cosA));
            float edgeSign = (float)Math.Sin(angle);
            float thickness = (1f - faceScale) * 5.2f + 1.4f;
            float bob = (float)Math.Sin(u * Math.PI * 2.0) * 1.8f;
            float cx = 24f, cy = 24f + bob;
            float rx = 13.5f * faceScale;
            float ry = 13.5f;
            float sheenX = -1.6f + 3.2f * ((u * 2f) % 1f);

            var p = new PixelBuf(W, H);
            p.SoftGlow(cx, cy, 20f, cGlow, 0.32f);

            // Extruded metallic coin side edge (solid cylinder so edge-on never hollows out)
            float edgeDir = edgeSign >= 0 ? 1f : -1f;
            int edgeSteps = (int)Math.Ceiling(thickness);
            for (int s = edgeSteps; s >= 1; s--) {
                float ox = cx + edgeDir * s;
                for (int y = 0; y < H; y++) {
                    for (int x = 0; x < W; x++) {
                        float nx = (x - ox) / Math.Max(rx, 1.5f);
                        float ny = (y - cy) / ry;
                        float d = nx * nx + ny * ny;
                        if (d <= 1.15f) {
                            bool reed = ((int)Math.Floor((y - cy + 16) * 0.65f) & 1) == 0;
                            RGBA ec = d > 0.98f ? cOut : (reed ? (s == 1 ? cGold : cRim) : cDeep);
                            p.Blend(x, y, ec, 1f);
                        }
                    }
                }
            }

            // Front face of the coin
            for (int y = 0; y < H; y++) {
                for (int x = 0; x < W; x++) {
                    float nx = (x - cx) / Math.Max(rx, 1.6f);
                    float ny = (y - cy) / ry;
                    float r2 = nx * nx + ny * ny;
                    if (r2 > 1.16f) continue;
                    float dist = (float)Math.Sqrt(r2);
                    if (dist > 0.99f) {
                        p.Blend(x, y, cOut, 1f);
                        continue;
                    }
                    // Outer beveled rim
                    if (dist > 0.78f) {
                        float light = -nx * 0.55f - ny * 0.75f;
                        RGBA rimCol = light > 0.35f ? cHi : (light > -0.2f ? cGold : cDeep);
                        p.Blend(x, y, rimCol, 1f);
                        continue;
                    }
                    // Recessed inner face with diagonal metallic shading + sweeping glint
                    float shade = (-nx * 0.45f - ny * 0.65f) * 0.5f + 0.5f;
                    float diag = (nx + ny) * 0.7f;
                    float sheen = Math.Max(0f, 1f - Math.Abs(diag - sheenX) / 0.38f);
                    RGBA baseCol = shade > 0.62f ? cHi : (shade > 0.32f ? cGold : cRim);
                    if (dist > 0.70f) baseCol = cDeep; // Inner groove ring
                    // Embossed 4-point arcane diamond star in the middle
                    float ax = Math.Abs(nx), ay = Math.Abs(ny);
                    bool star = (ax * 1.45f + ay < 0.52f && ax < 0.36f) || (ay * 1.45f + ax < 0.52f && ay < 0.36f);
                    bool starRim = !star && ((ax * 1.45f + ay < 0.62f && ax < 0.44f) || (ay * 1.45f + ax < 0.62f && ay < 0.44f));
                    if (star && faceScale > 0.25f) {
                        baseCol = ny < 0f ? cWhite : cHi;
                    } else if (starRim && faceScale > 0.25f) {
                        baseCol = cDeep;
                    }
                    if (sheen > 0.35f) baseCol = Lerp(baseCol, cWhite, sheen * 0.75f);
                    p.Blend(x, y, baseCol, 1f);
                }
            }

            // Orbiting sparkles around the coin
            for (int s = 0; s < 3; s++) {
                float ph = (u + s * 0.333f) % 1f;
                float sa = ph * (float)(Math.PI * 2.0) + s * 2.1f;
                float sr = 16.5f + (s % 2) * 2.5f;
                float sx = cx + (float)Math.Cos(sa) * sr;
                float sy = cy + (float)Math.Sin(sa) * sr * 0.85f;
                float tw = (float)Math.Sin(ph * Math.PI);
                if (tw > 0.25f) p.Sparkle4(sx, sy, tw > 0.75f ? 2 : 1, cWhite, cHi, tw);
            }

            frames.Add(p);
        }
        SaveSheetAndMeta(Path.Combine(fxRoot, "pickups", "gold-coin"), "gold-coin", "pickups/gold-coin", "Spinning Gold Coin", frames, 16, true, 24, 24);

        // 64x64 HUD Icon (from frame 0 at 32x32 scaled 2x)
        var icon = new PixelBuf(32, 32);
        float icx = 15.5f, icy = 15.5f;
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                float dx = (x - icx) / 12.5f, dy = (y - icy) / 12.5f;
                float d = (float)Math.Sqrt(dx * dx + dy * dy);
                if (d > 1.08f) continue;
                if (d > 0.96f) { icon.Blend(x, y, cOut, 1f); continue; }
                if (d > 0.76f) { icon.Blend(x, y, (-dx - dy > 0.2f) ? cHi : ((-dx - dy > -0.4f) ? cGold : cDeep), 1f); continue; }
                if (d > 0.68f) { icon.Blend(x, y, cDeep, 1f); continue; }
                float ax = Math.Abs(dx), ay = Math.Abs(dy);
                bool star = (ax * 1.4f + ay < 0.50f) || (ay * 1.4f + ax < 0.50f);
                RGBA col = star ? (dy < 0.05f ? cWhite : cHi) : ((-dx * 0.5f - dy * 0.7f > 0.25f) ? cHi : cGold);
                icon.Blend(x, y, col, 1f);
            }
        }
        icon.Sparkle4(24, 7, 2, cWhite, cHi, 0.95f);
        SaveScaledIcon(Path.Combine(uiRoot, "icon-gold-coin.png"), icon, 2);
    }

    // 2. Gold Collect Burst (96x96, 14f one-shot @ 28fps)
    public static void GenerateGoldBurst(string fxRoot) {
        int W = 96, H = 96, N = 14;
        float cx = 48f, cy = 48f;
        RGBA cDeep  = Hex("#a65a0c");
        RGBA cGold  = Hex("#ffc940");
        RGBA cHi    = Hex("#fff099");
        RGBA cWhite = Hex("#ffffff");

        var frames = new List<PixelBuf>();
        for (int fi = 0; fi < N; fi++) {
            float u = (float)fi / (N - 1);
            float ease = 1f - (float)Math.Pow(1f - u, 2.4);
            float fade = 1f - Smoothstep(0.48f, 1.0f, u);
            var p = new PixelBuf(W, H);

            if (u < 0.35f) {
                float fl = 1f - u / 0.35f;
                p.SoftGlow(cx, cy, 24f, cGold, fl * 0.75f);
                p.Sparkle4(cx, cy, (int)(12 * fl + 2), cWhite, cHi, fl);
            }

            float ringR = 8f + ease * 32f;
            float thick = 3.0f * (1f - u * 0.65f);
            for (int y = 0; y < H; y++) {
                for (int x = 0; x < W; x++) {
                    float d = (float)Math.Sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
                    float dr = Math.Abs(d - ringR);
                    if (dr <= thick) {
                        RGBA col = dr < thick * 0.4f ? cWhite : cGold;
                        p.Blend(x, y, col, (1f - dr / thick) * fade);
                    }
                }
            }

            for (int k = 0; k < 8; k++) {
                float a = k * (float)(Math.PI / 4.0) + 0.25f + u * 0.35f;
                float r = 10f + ease * 34f;
                float sx = cx + (float)Math.Cos(a) * r;
                float sy = cy + (float)Math.Sin(a) * r - u * 6f;
                p.SoftGlow(sx, sy, 4.5f, cGold, fade * 0.45f);
                p.Sparkle4(sx, sy, (k % 2 == 0) ? 2 : 1, cWhite, (k % 2 == 0) ? cHi : cDeep, fade);
            }
            frames.Add(p);
        }
        SaveSheetAndMeta(Path.Combine(fxRoot, "pickups", "gold-burst"), "gold-burst", "pickups/gold-burst", "Gold Collect Burst", frames, 28, false, 48, 48);
    }

    // 3. Arcane EXP Orb / Crystal Pickup (48x48, 16f loop @ 16fps) + 64x64 HUD Icon
    public static void GenerateExpOrb(string fxRoot, string uiRoot) {
        int W = 48, H = 48, N = 16;
        RGBA cOut    = Hex("#07223d");
        RGBA cDeep   = Hex("#0c5594");
        RGBA cMid    = Hex("#1da7eb");
        RGBA cCyan   = Hex("#62eeff");
        RGBA cBright = Hex("#cdfaff");
        RGBA cWhite  = Hex("#ffffff");
        RGBA cViolet = Hex("#8a7dff");

        var frames = new List<PixelBuf>();
        for (int fi = 0; fi < N; fi++) {
            float u = (float)fi / N;
            float bob = (float)Math.Sin(u * Math.PI * 2.0) * 2.0f;
            float pulse = 0.85f + 0.15f * (float)Math.Sin(u * Math.PI * 4.0);
            float cx = 24f, cy = 24f + bob;

            var p = new PixelBuf(W, H);
            // Soft outer arcane aura
            p.SoftGlow(cx, cy, 21f, cMid, 0.34f * pulse);
            p.SoftGlow(cx, cy, 13f, cCyan, 0.38f * pulse);

            // Back half of tilted orbiting rune ring
            for (int k = 0; k < 24; k++) {
                float a = u * (float)(Math.PI * 2.0) + k * (float)(Math.PI * 2.0 / 24.0);
                if (Math.Sin(a) >= 0) continue;
                float rx = cx + (float)Math.Cos(a) * 16.5f;
                float ry = cy + (float)Math.Sin(a) * 6.5f + (float)Math.Cos(a) * 4.0f;
                p.Blend((int)Math.Round(rx), (int)Math.Round(ry), (k % 3 == 0) ? cBright : cViolet, 0.55f);
            }

            // Faceted diamond-octahedron arcane EXP crystal
            float rX = 9.5f, rY = 12.8f;
            float spinPhase = (float)Math.Sin(u * Math.PI * 2.0) * 3.5f;
            for (int y = 0; y < H; y++) {
                for (int x = 0; x < W; x++) {
                    float dx = (x - cx) / rX;
                    float dy = (y - cy) / rY;
                    // Cut-diamond silhouette
                    float diamond = Math.Abs(dx) * 0.88f + Math.Abs(dy) * 0.78f;
                    float oct = Math.Max(Math.Abs(dx) * 0.92f, Math.Abs(dy) * 0.90f);
                    float shape = Math.Max(diamond, oct);
                    if (shape > 1.08f) continue;
                    if (shape > 0.95f) {
                        p.Blend(x, y, cOut, 1f);
                        continue;
                    }
                    // Facet lighting rotating with spinPhase
                    float ridge = (x - cx) - spinPhase * (1f - Math.Abs(dy) * 0.45f);
                    bool topHalf = dy < 0f;
                    bool leftFacet = ridge < 0f;
                    RGBA col;
                    if (Math.Abs(ridge) < 0.62f && Math.Abs(dy) < 0.68f) {
                        col = topHalf ? cWhite : cBright; // Crisp slender crystal facet ridge
                    } else if (topHalf && leftFacet) {
                        col = cBright;
                    } else if (topHalf && !leftFacet) {
                        col = cCyan;
                    } else if (!topHalf && leftFacet) {
                        col = cMid;
                    } else {
                        col = cDeep;
                    }
                    // Glowing inner core
                    float coreD = (float)Math.Sqrt(dx * dx + dy * dy);
                    if (coreD < 0.36f) col = Lerp(col, cWhite, (1f - coreD / 0.36f) * 0.72f * pulse);
                    p.Blend(x, y, col, 1f);
                }
            }

            // Front half of tilted orbiting energy ring + comet wisps
            for (int k = 0; k < 24; k++) {
                float a = u * (float)(Math.PI * 2.0) + k * (float)(Math.PI * 2.0 / 24.0);
                if (Math.Sin(a) < 0) continue;
                float rx = cx + (float)Math.Cos(a) * 16.5f;
                float ry = cy + (float)Math.Sin(a) * 6.5f + (float)Math.Cos(a) * 4.0f;
                p.Blend((int)Math.Round(rx), (int)Math.Round(ry), (k % 3 == 0) ? cWhite : cCyan, 0.88f);
            }

            // Two orbiting arcane motes
            for (int m = 0; m < 2; m++) {
                float ma = u * (float)(Math.PI * 2.0) + m * (float)Math.PI;
                float mx = cx + (float)Math.Cos(ma) * 16.5f;
                float my = cy + (float)Math.Sin(ma) * 6.5f + (float)Math.Cos(ma) * 4.0f;
                p.Sparkle4(mx, my, 2, cWhite, cCyan, 0.95f);
            }
            frames.Add(p);
        }
        SaveSheetAndMeta(Path.Combine(fxRoot, "pickups", "exp-orb"), "exp-orb", "pickups/exp-orb", "Arcane EXP Crystal Orb", frames, 16, true, 24, 24);

        // 64x64 HUD Icon
        var icon = new PixelBuf(32, 32);
        float icx = 15.5f, icy = 15.5f;
        icon.SoftGlow(icx, icy, 14f, cMid, 0.35f);
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                float dx = (x - icx) / 9.2f, dy = (y - icy) / 12.2f;
                float shape = Math.Max(Math.Abs(dx) * 0.88f + Math.Abs(dy) * 0.78f, Math.Max(Math.Abs(dx) * 0.92f, Math.Abs(dy) * 0.90f));
                if (shape > 1.08f) continue;
                if (shape > 0.94f) { icon.Blend(x, y, cOut, 1f); continue; }
                RGBA col = (dy < 0f) ? (dx < 0f ? cBright : cCyan) : (dx < 0f ? cMid : cDeep);
                if (Math.Abs(x - icx) < 1.0f && Math.Abs(dy) < 0.72f) col = cWhite;
                icon.Blend(x, y, col, 1f);
            }
        }
        icon.Sparkle4(24, 8, 2, cWhite, cCyan, 1f);
        SaveScaledIcon(Path.Combine(uiRoot, "icon-exp-orb.png"), icon, 2);
    }

    // 4. Big Fierce Melee Enemy Cleave Arc (160x128, 12f one-shot @ 28fps)
    public static void GenerateEnemyCleave(string fxRoot) {
        int W = 160, H = 128, N = 12;
        float cx = 62f, cy = 64f;
        RGBA cDark   = Hex("#4d0d1a");
        RGBA cCrim   = Hex("#d92b3a");
        RGBA cOrange = Hex("#ff7b29");
        RGBA cGold   = Hex("#ffd966");
        RGBA cWhite  = Hex("#fffdf2");

        var frames = new List<PixelBuf>();
        for (int fi = 0; fi < N; fi++) {
            float u = (float)fi / (N - 1);
            float sweep = Smoothstep(0.0f, 0.52f, u);
            float fade = 1f - Smoothstep(0.45f, 1.0f, u);
            float headA = -1.75f + sweep * 3.35f;
            float tailA = headA - (1.95f * (1f - u * 0.45f));

            var p = new PixelBuf(W, H);
            for (int y = 0; y < H; y++) {
                for (int x = 0; x < W; x++) {
                    float dx = (x - cx) / 1.12f;
                    float dy = (y - cy) / 0.88f;
                    float r = (float)Math.Sqrt(dx * dx + dy * dy);
                    if (r < 22f || r > 64f) continue;
                    float a = (float)Math.Atan2(dy, dx);
                    if (a < tailA || a > headA) continue;
                    float tAlong = Clamp01((a - tailA) / Math.Max(0.01f, headA - tailA));
                    // Taper thickness toward the trailing tail
                    float outerR = 56f + 3f * (float)Math.Sin(tAlong * Math.PI);
                    float width = (20f + 9f * (1f - u)) * (0.25f + 0.75f * (float)Math.Pow(tAlong, 0.65));
                    float innerR = outerR - width;
                    if (r < innerR || r > outerR) continue;
                    float nr = (r - innerR) / Math.Max(1f, width); // 0 inner .. 1 outer cutting edge
                    float alpha = fade * (0.35f + 0.65f * tAlong);
                    if (u > 0.55f && alpha < Bayer(x, y) * 0.9f) continue;
                    RGBA col;
                    if (nr > 0.84f && tAlong > 0.45f) col = cWhite;
                    else if (nr > 0.64f) col = Lerp(cOrange, cGold, tAlong);
                    else if (nr > 0.34f) col = Lerp(cCrim, cOrange, tAlong * 0.7f);
                    else col = cDark;
                    p.Blend(x, y, col, alpha);
                }
            }
            // Cutting edge tip flare + flying embers
            if (u < 0.75f) {
                float tx = cx + (float)Math.Cos(headA) * 56f * 1.12f;
                float ty = cy + (float)Math.Sin(headA) * 56f * 0.88f;
                p.SoftGlow(tx, ty, 13f, cOrange, fade * 0.65f);
                p.Sparkle4(tx, ty, 5, cWhite, cGold, fade);
            }
            for (int s = 0; s < 10; s++) {
                float sa = -1.3f + s * 0.28f;
                if (sa > headA) continue;
                float sr = 54f + u * (12f + (s % 3) * 6f);
                float sx = cx + (float)Math.Cos(sa) * sr * 1.12f;
                float sy = cy + (float)Math.Sin(sa) * sr * 0.88f;
                p.Disc(sx, sy, (s % 2 == 0) ? 1.5f : 1.0f, (s % 2 == 0) ? cGold : cOrange, fade * 0.9f);
            }
            frames.Add(p);
        }
        SaveSheetAndMeta(Path.Combine(fxRoot, "melee", "enemy-cleave"), "enemy-cleave", "melee/enemy-cleave", "Melee Enemy Wide Cleave", frames, 28, false, 62, 64);
    }

    // 5. Undead Executioner: Spectral Scythe Wave Projectile (128x96, 12f loop @ 22fps)
    public static void GenerateReaperScytheWave(string fxRoot) {
        int W = 128, H = 96, N = 12;
        float cx = 64f, cy = 48f;
        RGBA cVoid  = Hex("#16081c");
        RGBA cDeep  = Hex("#6e1030");
        RGBA cCrim  = Hex("#e62e4d");
        RGBA cPink  = Hex("#ff7894");
        RGBA cWhite = Hex("#fff0f5");

        var frames = new List<PixelBuf>();
        for (int fi = 0; fi < N; fi++) {
            float u = (float)fi / N;
            float spin = u * (float)(Math.PI * 2.0);
            var p = new PixelBuf(W, H);
            p.SoftGlow(cx, cy, 40f, cDeep, 0.36f);

            // Twin spinning spectral scythe crescents
            for (int blade = 0; blade < 2; blade++) {
                float baseA = spin + blade * (float)Math.PI;
                for (int y = 0; y < H; y++) {
                    for (int x = 0; x < W; x++) {
                        float dx = (x - cx) / 1.25f;
                        float dy = (y - cy) / 0.82f;
                        float r = (float)Math.Sqrt(dx * dx + dy * dy);
                        if (r < 14f || r > 44f) continue;
                        float a = (float)Math.Atan2(dy, dx);
                        float diff = (float)Math.Atan2(Math.Sin(a - baseA), Math.Cos(a - baseA));
                        if (diff < -1.85f || diff > 0.35f) continue;
                        float t = Clamp01((diff + 1.85f) / 2.20f);
                        float outerR = 40f + 3f * (float)Math.Sin(t * Math.PI);
                        float width = 18f * (0.18f + 0.82f * (float)Math.Pow(t, 0.7));
                        if (r < outerR - width || r > outerR) continue;
                        float nr = (r - (outerR - width)) / Math.Max(1f, width);
                        RGBA col = nr > 0.84f ? cWhite : (nr > 0.58f ? cPink : (nr > 0.28f ? cCrim : cVoid));
                        p.Blend(x, y, col, 0.42f + 0.58f * t);
                    }
                }
            }
            // Swirling center eye & ghostly wisps
            p.Disc(cx, cy, 7f, cVoid, 0.92f);
            p.Disc(cx, cy, 4f, cCrim, 0.95f);
            p.Sparkle4(cx, cy, 4, cWhite, cPink, 0.95f);
            for (int m = 0; m < 6; m++) {
                float ma = spin + m * (float)(Math.PI / 3.0);
                float mr = 32f + (m % 2) * 8f;
                p.Sparkle4(cx + (float)Math.Cos(ma) * mr * 1.2f, cy + (float)Math.Sin(ma) * mr * 0.75f, 2, cWhite, cCrim, 0.85f);
            }
            frames.Add(p);
        }
        SaveSheetAndMeta(Path.Combine(fxRoot, "bosses", "reaper-scythe-wave"), "reaper-scythe-wave", "bosses/reaper-scythe-wave", "Reaper Spectral Scythe Wave", frames, 22, true, 64, 48);
    }

    // 6. Undead Executioner: Void Spikes Eruption (144x128, 16f one-shot @ 24fps)
    public static void GenerateReaperVoidSpikes(string fxRoot) {
        int W = 144, H = 128, N = 16;
        float cx = 72f, baseY = 104f;
        RGBA cVoid  = Hex("#120818");
        RGBA cDark  = Hex("#4d102a");
        RGBA cCrim  = Hex("#e02847");
        RGBA cRose  = Hex("#ff7a96");
        RGBA cWhite = Hex("#fff0f5");

        var frames = new List<PixelBuf>();
        float[,] spikes = {
            { -34f, 44f, 11f, -0.28f },
            { -16f, 64f, 13f, -0.14f },
            {   0f, 82f, 16f,  0.00f },
            {  16f, 66f, 13f,  0.14f },
            {  34f, 46f, 11f,  0.28f }
        };
        for (int fi = 0; fi < N; fi++) {
            float u = (float)fi / (N - 1);
            float rise = u < 0.25f ? Smoothstep(0f, 0.25f, u) : (u < 0.68f ? 1f : 1f - Smoothstep(0.68f, 1.0f, u));
            float fade = 1f - Smoothstep(0.65f, 1.0f, u);
            var p = new PixelBuf(W, H);

            // Ground fissure glow
            for (int y = (int)baseY - 12; y <= (int)baseY + 14; y++) {
                for (int x = 18; x < W - 18; x++) {
                    float dx = (x - cx) / 52f, dy = (y - baseY) / 11f;
                    float d = dx * dx + dy * dy;
                    if (d < 1.0f) {
                        RGBA gc = d < 0.35f ? cCrim : (d < 0.72f ? cDark : cVoid);
                        p.Blend(x, y, gc, (1f - d) * fade * 0.92f);
                    }
                }
            }
            if (u > 0.12f && u < 0.42f) {
                float fl = 1f - Math.Abs(u - 0.24f) / 0.18f;
                p.SoftGlow(cx, baseY - 12f, 46f, cCrim, fl * 0.55f);
            }

            // Five jagged obsidian-crimson spikes punching up
            for (int s = 0; s < 5; s++) {
                float ox = cx + spikes[s, 0];
                float h = spikes[s, 1] * rise;
                float hw = spikes[s, 2] * (0.65f + 0.35f * rise);
                float lean = spikes[s, 3] * h;
                if (h < 3f) continue;
                float tipX = ox + lean, tipY = baseY - h;
                p.Triangle(ox - hw, baseY + 2f, ox + hw, baseY + 2f, tipX, tipY, cVoid, fade);
                p.Triangle(ox - hw * 0.55f, baseY, ox + hw * 0.2f, baseY, tipX, tipY + 3f, cDark, fade);
                p.Line(ox - hw, baseY + 1f, tipX, tipY, cCrim, fade, 1.8f);
                p.Line(ox + hw, baseY + 1f, tipX, tipY, cRose, fade, 1.6f);
                if (u < 0.45f) p.Line(ox, baseY - 4f, tipX, tipY + 2f, cWhite, fade * 0.85f, 1.2f);
            }

            // Rising shadow-crimson shards
            for (int k = 0; k < 10; k++) {
                float sx = cx + ((k - 4.5f) * 11f) + (float)Math.Sin(k * 2.1f) * 6f;
                float sy = baseY - 10f - u * (54f + (k % 3) * 18f);
                p.Sparkle4(sx, sy, (k % 3 == 0) ? 2 : 1, cWhite, (k % 2 == 0) ? cRose : cCrim, fade);
            }
            frames.Add(p);
        }
        SaveSheetAndMeta(Path.Combine(fxRoot, "bosses", "reaper-void-spikes"), "reaper-void-spikes", "bosses/reaper-void-spikes", "Reaper Void Spikes Eruption", frames, 24, false, 72, 104);
    }

    // 7. Necromancer: Flaming Spectral Skull Bolt (96x72, 12f loop @ 20fps)
    public static void GenerateNecroSkullBolt(string fxRoot) {
        int W = 96, H = 72, N = 12;
        float cx = 56f, cy = 36f;
        RGBA cDark  = Hex("#0b241d");
        RGBA cGreen = Hex("#1ed982");
        RGBA cMint  = Hex("#8cffc7");
        RGBA cViol  = Hex("#8e44ff");
        RGBA cBone  = Hex("#e8f2ea");
        RGBA cWhite = Hex("#ffffff");

        var frames = new List<PixelBuf>();
        for (int fi = 0; fi < N; fi++) {
            float u = (float)fi / N;
            var p = new PixelBuf(W, H);
            p.SoftGlow(cx, cy, 26f, cGreen, 0.35f);

            // Trailing necrotic flame tail to the left
            for (int t = 0; t < 18; t++) {
                float frac = (float)t / 17f;
                float tx = cx - 6f - frac * 42f;
                float ty = cy + (float)Math.Sin(u * Math.PI * 2.0 + frac * 5.5f) * (3.5f + frac * 4.5f);
                float r = (12f - frac * 9.5f) * (0.85f + 0.15f * (float)Math.Sin(u * Math.PI * 4.0 + t));
                RGBA col = frac < 0.35f ? cMint : (frac < 0.72f ? cGreen : cViol);
                p.Disc(tx, ty, Math.Max(1.5f, r), col, (1f - frac * 0.78f) * 0.85f);
            }

            // Crisp pixel-art spectral skull head
            float bob = (float)Math.Sin(u * Math.PI * 2.0) * 1.5f;
            float sy = cy + bob;
            p.Disc(cx, sy - 2f, 11.5f, cDark, 1f);
            p.Disc(cx, sy - 2f, 9.8f, cBone, 1f);
            p.Disc(cx, sy - 4f, 6.5f, cWhite, 0.9f);
            // Jaw
            for (int y = (int)sy + 5; y <= (int)sy + 11; y++)
                for (int x = (int)cx - 6; x <= (int)cx + 6; x++)
                    if (((x - (int)cx) & 1) == 0 || y < (int)sy + 8)
                        p.Blend(x, y, y == (int)sy + 11 ? cDark : cBone, 1f);
            // Hollow glowing eye sockets & nose
            p.Disc(cx - 4f, sy - 1f, 3.0f, cDark, 1f);
            p.Disc(cx + 4f, sy - 1f, 3.0f, cDark, 1f);
            p.Disc(cx - 4f, sy - 1f, 1.6f, cMint, 1f);
            p.Disc(cx + 4f, sy - 1f, 1.6f, cMint, 1f);
            p.Blend((int)cx, (int)sy + 3, cDark, 1f);
            p.Blend((int)cx, (int)sy + 4, cDark, 1f);
            // Crown soulfire sparks
            for (int s = 0; s < 5; s++) {
                float ph = (u + s * 0.2f) % 1f;
                float fx = cx - 4f - ph * 26f + (s - 2) * 3f;
                float fy = sy - 10f - (float)Math.Sin(ph * Math.PI) * 9f + (s % 2) * 16f;
                p.Sparkle4(fx, fy, 1, cWhite, cGreen, 1f - ph);
            }
            frames.Add(p);
        }
        SaveSheetAndMeta(Path.Combine(fxRoot, "bosses", "necro-skull-bolt"), "necro-skull-bolt", "bosses/necro-skull-bolt", "Necromancer Skull Bolt", frames, 20, true, 56, 36);
    }

    // 8. Necromancer: Soul Nova / Cursed Rune Eruption (160x144, 18f one-shot @ 24fps)
    public static void GenerateNecroSoulNova(string fxRoot) {
        int W = 160, H = 144, N = 18;
        float cx = 80f, cy = 96f;
        RGBA cDark  = Hex("#120c24");
        RGBA cViol  = Hex("#7c3aed");
        RGBA cGreen = Hex("#22e58a");
        RGBA cMint  = Hex("#a8ffd8");
        RGBA cWhite = Hex("#ffffff");

        var frames = new List<PixelBuf>();
        for (int fi = 0; fi < N; fi++) {
            float u = (float)fi / (N - 1);
            float ease = 1f - (float)Math.Pow(1f - u, 2.2);
            float fade = 1f - Smoothstep(0.58f, 1.0f, u);
            var p = new PixelBuf(W, H);

            // Expanding cursed ground ring
            float rx = 18f + ease * 56f, ry = 8f + ease * 24f;
            for (int y = 0; y < H; y++) {
                for (int x = 0; x < W; x++) {
                    float dx = (x - cx) / rx, dy = (y - cy) / ry;
                    float d = (float)Math.Sqrt(dx * dx + dy * dy);
                    if (Math.Abs(d - 1.0f) < 0.14f) {
                        RGBA col = Math.Abs(d - 1.0f) < 0.05f ? cMint : cViol;
                        p.Blend(x, y, col, fade * 0.92f);
                    }
                }
            }

            // Rising emerald-violet soul pillar
            float pillarH = 92f * Smoothstep(0f, 0.35f, u);
            float pillarW = (30f * (1f - u * 0.45f)) * (0.65f + 0.35f * (float)Math.Sin(u * Math.PI));
            for (int y = Math.Max(4, (int)(cy - pillarH)); y <= (int)cy + 8; y++) {
                float ny = (cy - y) / Math.Max(1f, pillarH);
                float wave = (float)Math.Sin(ny * 8f - u * 12f) * 3.5f;
                for (int x = (int)(cx - pillarW - 6); x <= (int)(cx + pillarW + 6); x++) {
                    float dist = Math.Abs(x - (cx + wave)) / Math.Max(2f, pillarW * (1f - ny * 0.35f));
                    if (dist >= 1f) continue;
                    RGBA col = dist < 0.32f ? cWhite : (dist < 0.62f ? cMint : (dist < 0.85f ? cGreen : cViol));
                    float a = (1f - dist) * fade * (1f - ny * 0.35f);
                    if (a > 0.12f) p.Blend(x, y, col, a);
                }
            }

            // Spiraling soul wisps climbing the pillar
            for (int k = 0; k < 10; k++) {
                float a = u * 8.5f + k * (float)(Math.PI * 2.0 / 10.0);
                float h = (u * 90f + k * 9f) % 92f;
                float sx = cx + (float)Math.Cos(a) * (20f + ease * 26f);
                float sy = cy - h;
                p.SoftGlow(sx, sy, 6f, (k % 2 == 0) ? cGreen : cViol, fade * 0.5f);
                p.Sparkle4(sx, sy, (k % 2 == 0) ? 3 : 2, cWhite, (k % 2 == 0) ? cMint : cViol, fade);
            }
            frames.Add(p);
        }
        SaveSheetAndMeta(Path.Combine(fxRoot, "bosses", "necro-soul-nova"), "necro-soul-nova", "bosses/necro-soul-nova", "Necromancer Soul Nova", frames, 24, false, 80, 96);
    }

    // 9. Demon Slime: Magma Leap / Volcanic Wave Eruption (160x128, 16f one-shot @ 24fps)
    public static void GenerateSlimeMagmaWave(string fxRoot) {
        int W = 160, H = 128, N = 16;
        float cx = 80f, cy = 90f;
        RGBA cChar   = Hex("#2b0a08");
        RGBA cRed    = Hex("#c92412");
        RGBA cOrange = Hex("#ff6a1a");
        RGBA cGold   = Hex("#ffd24d");
        RGBA cWhite  = Hex("#fffce0");

        var frames = new List<PixelBuf>();
        for (int fi = 0; fi < N; fi++) {
            float u = (float)fi / (N - 1);
            float ease = 1f - (float)Math.Pow(1f - u, 2.3);
            float fade = 1f - Smoothstep(0.55f, 1.0f, u);
            var p = new PixelBuf(W, H);

            // Opening flash dome
            if (u < 0.35f) {
                float fl = 1f - u / 0.35f;
                p.SoftGlow(cx, cy - 8f, 48f, cOrange, fl * 0.72f);
                p.SoftGlow(cx, cy - 8f, 24f, cWhite, fl * 0.65f);
            }

            // Dual expanding molten shockwave rings on the ground
            for (int ring = 0; ring < 2; ring++) {
                float rScale = ring == 0 ? 1.0f : 0.68f;
                float rx = (16f + ease * 58f) * rScale;
                float ry = (7f + ease * 24f) * rScale;
                for (int y = 0; y < H; y++) {
                    for (int x = 0; x < W; x++) {
                        float dx = (x - cx) / rx, dy = (y - cy) / ry;
                        float d = (float)Math.Sqrt(dx * dx + dy * dy);
                        if (Math.Abs(d - 1.0f) < 0.16f) {
                            RGBA col = Math.Abs(d - 1.0f) < 0.055f ? cWhite : (ring == 0 ? cGold : cOrange);
                            p.Blend(x, y, col, fade * 0.95f);
                        }
                    }
                }
            }

            // Erupting crown of molten flame plumes around the impact
            for (int k = 0; k < 12; k++) {
                float a = k * (float)(Math.PI * 2.0 / 12.0);
                float rad = 10f + ease * 46f;
                float px = cx + (float)Math.Cos(a) * rad;
                float py = cy + (float)Math.Sin(a) * rad * 0.42f;
                float arcY = py - (float)Math.Sin(u * Math.PI) * (32f + (k % 3) * 16f);
                float blobR = (7.5f - u * 4.5f) * (k % 2 == 0 ? 1.15f : 0.85f);
                p.Disc(px, arcY, Math.Max(1.5f, blobR + 1.5f), cChar, fade * 0.85f);
                p.Disc(px, arcY, Math.Max(1.2f, blobR), (k % 2 == 0) ? cOrange : cRed, fade);
                p.Disc(px, arcY - 1f, Math.Max(1.0f, blobR * 0.55f), cGold, fade);
                if (u < 0.45f) p.Sparkle4(px, arcY - 4f, 2, cWhite, cGold, fade);
            }
            frames.Add(p);
        }
        SaveSheetAndMeta(Path.Combine(fxRoot, "bosses", "slime-magma-wave"), "slime-magma-wave", "bosses/slime-magma-wave", "Demon Slime Magma Wave", frames, 24, false, 80, 90);
    }
}
'@

Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing
[PickupAndBossAssetGen]::GenerateGoldCoin($fxRoot, $uiRoot)
[PickupAndBossAssetGen]::GenerateGoldBurst($fxRoot)
[PickupAndBossAssetGen]::GenerateExpOrb($fxRoot, $uiRoot)
[PickupAndBossAssetGen]::GenerateEnemyCleave($fxRoot)
[PickupAndBossAssetGen]::GenerateReaperScytheWave($fxRoot)
[PickupAndBossAssetGen]::GenerateReaperVoidSpikes($fxRoot)
[PickupAndBossAssetGen]::GenerateNecroSkullBolt($fxRoot)
[PickupAndBossAssetGen]::GenerateNecroSoulNova($fxRoot)
[PickupAndBossAssetGen]::GenerateSlimeMagmaWave($fxRoot)
Write-Output "Generated all pickup, melee cleave, and Basement mini-boss assets successfully!"
