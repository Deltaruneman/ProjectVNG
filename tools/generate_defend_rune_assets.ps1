param()
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$fxRoot = Join-Path $root 'assets\effects\pixelfx\arcane'
$iconOut = Join-Path $root 'assets\ui\skill_icons_v1\action_defend.png'

$code = @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Text;

public static class DefendRuneAssetGen {
    private static readonly float[] BAYER = {
        0.5f/16f,  8.5f/16f,  2.5f/16f, 10.5f/16f,
       12.5f/16f,  4.5f/16f, 14.5f/16f,  6.5f/16f,
        3.5f/16f, 11.5f/16f,  1.5f/16f,  9.5f/16f,
       15.5f/16f,  7.5f/16f, 13.5f/16f,  5.5f/16f
    };

    // 12 crisp 5x7 Elder-Futhark-inspired ancient arcane runes
    private static readonly string[][] RUNES = new string[][] {
        new[] { ".#.#.", ".##..", ".#.#.", ".#...", ".#...", ".#...", ".#..." }, // Fehu
        new[] { ".###.", ".#.#.", ".#.#.", ".#.#.", ".#.#.", ".#.#.", "#...#" }, // Uruz
        new[] { ".#...", ".##..", ".#.#.", ".#.#.", ".##..", ".#...", ".#..." }, // Thurisaz
        new[] { ".#...", ".##..", ".#.#.", ".##..", ".#.#.", ".#...", ".#..." }, // Ansuz
        new[] { ".##..", ".#.#.", ".##..", ".#.#.", ".#.#.", ".#..#", ".#..." }, // Raido
        new[] { "...#.", "..#..", ".#...", "#....", ".#...", "..#..", "...#." }, // Kenaz
        new[] { "#...#", ".#.#.", "..#..", ".#.#.", "#...#", ".#.#.", "#...#" }, // Gebo-star
        new[] { ".#...", ".##..", ".#.#.", ".##..", ".#...", ".#...", ".#..." }, // Wunjo
        new[] { "#...#", "#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#" }, // Hagalaz
        new[] { "..#..", "..#..", ".###.", "..#..", "..#..", ".#.#.", "..#.." }, // Algiz/Nauthiz
        new[] { "..#..", ".#.#.", "#...#", ".#.#.", "..#..", ".#.#.", "..#.." }, // Ingwaz
        new[] { ".###.", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", ".###." }, // Dagaz-sigil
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

    private static float Bayer(int x, int y) {
        return BAYER[((y & 3) << 2) | (x & 3)];
    }

    private static float Clamp01(float v) {
        return v < 0f ? 0f : (v > 1f ? 1f : v);
    }

    private static float Smoothstep(float e0, float e1, float x) {
        float t = Clamp01((x - e0) / (e1 - e0));
        return t * t * (3f - 2f * t);
    }

    private static float AngleGap(float a, float b) {
        return Math.Abs((float)Math.Atan2(Math.Sin(a - b), Math.Cos(a - b)));
    }

    private static RGBA Lerp(RGBA a, RGBA b, float t) {
        t = Clamp01(t);
        return new RGBA(
            a.R + (b.R - a.R) * t,
            a.G + (b.G - a.G) * t,
            a.B + (b.B - a.B) * t,
            a.A + (b.A - a.A) * t
        );
    }

    private class PixelBuf {
        public int W, H;
        public float[] R, G, B, A;
        public PixelBuf(int w, int h) {
            W = w; H = h;
            R = new float[w * h];
            G = new float[w * h];
            B = new float[w * h];
            A = new float[w * h];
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

        public void Line(float x0, float y0, float x1, float y1, RGBA c, float alpha = 1f, bool dither = false) {
            int steps = Math.Max(1, (int)Math.Ceiling(Math.Max(Math.Abs(x1 - x0), Math.Abs(y1 - y0)) * 1.4f));
            for (int s = 0; s <= steps; s++) {
                float t = (float)s / steps;
                int px = (int)Math.Round(x0 + (x1 - x0) * t);
                int py = (int)Math.Round(y0 + (y1 - y0) * t);
                if (!dither || alpha >= Bayer(px, py)) {
                    Blend(px, py, c, dither ? 1f : alpha);
                }
            }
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
                    if (a > 0.02f) AddGlow(x, y, c, a);
                }
            }
        }

        public void Sparkle4(float cx, float cy, int arm, RGBA core, RGBA rim, float alpha = 1f) {
            int x = (int)Math.Round(cx);
            int y = (int)Math.Round(cy);
            Blend(x, y, core, alpha);
            for (int k = 1; k <= arm; k++) {
                float a = alpha * (1f - (float)k / (arm + 1.2f));
                RGBA col = k == 1 ? core : rim;
                Blend(x + k, y, col, a);
                Blend(x - k, y, col, a);
                Blend(x, y + k, col, a);
                Blend(x, y - k, col, a);
            }
            if (arm >= 2) {
                Blend(x + 1, y + 1, rim, alpha * 0.45f);
                Blend(x - 1, y + 1, rim, alpha * 0.45f);
                Blend(x + 1, y - 1, rim, alpha * 0.45f);
                Blend(x - 1, y - 1, rim, alpha * 0.45f);
            }
        }

        public void DrawRune(int runeIdx, float cx, float cy, float angleRad, RGBA mainCol, RGBA edgeCol, float alpha = 1f, float scale = 1f) {
            string[] g = RUNES[((runeIdx % RUNES.Length) + RUNES.Length) % RUNES.Length];
            int gh = g.Length;
            int gw = g[0].Length;
            float cosA = (float)Math.Cos(angleRad);
            float sinA = (float)Math.Sin(angleRad);
            // Edge shadow pass
            if (edgeCol.A > 0.01f) {
                for (int ry = 0; ry < gh; ry++) {
                    for (int rx = 0; rx < gw; rx++) {
                        if (g[ry][rx] != '#') continue;
                        float lx = (rx - (gw - 1) * 0.5f) * scale;
                        float ly = (ry - (gh - 1) * 0.5f) * scale;
                        int px = (int)Math.Round(cx + lx * cosA - ly * sinA);
                        int py = (int)Math.Round(cy + lx * sinA + ly * cosA);
                        Blend(px + 1, py, edgeCol, alpha * 0.55f);
                        Blend(px - 1, py, edgeCol, alpha * 0.55f);
                        Blend(px, py + 1, edgeCol, alpha * 0.55f);
                        Blend(px, py - 1, edgeCol, alpha * 0.55f);
                    }
                }
            }
            // Main glyph pixels
            for (int ry = 0; ry < gh; ry++) {
                for (int rx = 0; rx < gw; rx++) {
                    if (g[ry][rx] != '#') continue;
                    float lx = (rx - (gw - 1) * 0.5f) * scale;
                    float ly = (ry - (gh - 1) * 0.5f) * scale;
                    int px = (int)Math.Round(cx + lx * cosA - ly * sinA);
                    int py = (int)Math.Round(cy + lx * sinA + ly * cosA);
                    Blend(px, py, mainCol, alpha);
                }
            }
        }

        public void CopyToBitmap(Bitmap bmp, int ox, int oy) {
            for (int y = 0; y < H; y++) {
                for (int x = 0; x < W; x++) {
                    int i = y * W + x;
                    int a = (int)Math.Round(Clamp01(A[i]) * 255f);
                    if (a <= 0) continue;
                    int r = (int)Math.Round(Clamp01(R[i]) * 255f);
                    int g = (int)Math.Round(Clamp01(G[i]) * 255f);
                    int b = (int)Math.Round(Clamp01(B[i]) * 255f);
                    bmp.SetPixel(ox + x, oy + y, Color.FromArgb(a, r, g, b));
                }
            }
        }
    }

    private static void SaveSheetAndMeta(string outDir, string name, string fxId, string displayName, List<PixelBuf> frames, int fps, bool loop, int pivotX, int pivotY) {
        Directory.CreateDirectory(outDir);
        int n = frames.Count;
        int w = frames[0].W;
        int h = frames[0].H;
        int cols = Math.Min(n, Math.Max(1, (int)Math.Ceiling(Math.Sqrt((double)(n * h) / w))));
        int rows = (int)Math.Ceiling((double)n / cols);

        string pngPath = Path.Combine(outDir, name + ".png");
        using (Bitmap sheet = new Bitmap(cols * w, rows * h, PixelFormat.Format32bppArgb)) {
            for (int i = 0; i < n; i++) {
                int cx = (i % cols) * w;
                int cy = (i / cols) * h;
                frames[i].CopyToBitmap(sheet, cx, cy);
            }
            sheet.Save(pngPath, ImageFormat.Png);
        }

        // Contact preview sheet on dark backdrop for easy visual inspection
        int previewCount = Math.Min(n, 12);
        int pCols = Math.Min(previewCount, 4);
        int pRows = (int)Math.Ceiling((double)previewCount / pCols);
        int pad = 6;
        using (Bitmap contact = new Bitmap(pad + pCols * (w + pad), pad + pRows * (h + pad), PixelFormat.Format32bppArgb)) {
            using (Graphics g = Graphics.FromImage(contact)) {
                g.Clear(Color.FromArgb(255, 16, 18, 28));
            }
            for (int k = 0; k < previewCount; k++) {
                int fi = previewCount == 1 ? 0 : (int)Math.Round((double)k * (n - 1) / (previewCount - 1));
                int px = pad + (k % pCols) * (w + pad);
                int py = pad + (k / pCols) * (h + pad);
                // Composite onto dark tile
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

        // Aseprite/PixelFX-compatible JSON
        int durMs = (int)Math.Round(1000.0 / fps);
        StringBuilder sb = new StringBuilder();
        sb.AppendLine("{");
        sb.AppendLine("  \"frames\": [");
        for (int i = 0; i < n; i++) {
            int cx = (i % cols) * w;
            int cy = (i / cols) * h;
            sb.AppendFormat("    {{ \"filename\": \"{0} {1}\", \"frame\": {{ \"x\": {2}, \"y\": {3}, \"w\": {4}, \"h\": {5} }}, \"rotated\": false, \"trimmed\": false, \"spriteSourceSize\": {{ \"x\": 0, \"y\": 0, \"w\": {4}, \"h\": {5} }}, \"sourceSize\": {{ \"w\": {4}, \"h\": {5} }}, \"duration\": {6} }}{7}\n",
                name, i, cx, cy, w, h, durMs, i < n - 1 ? "," : "");
        }
        sb.AppendLine("  ],");
        sb.AppendLine("  \"meta\": {");
        sb.AppendLine("    \"app\": \"ProjectVNG DefendRuneAssetGen\",");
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

    // 1. Upright Circular Ancient Rune Barrier enveloping the character (128x128, 32f loop @ 24fps)
    public static void GenerateRuneShieldDome(string fxRoot) {
        int W = 128, H = 128, N = 32;
        float cx = 64f, cy = 64f;
        float rOuter = 54f, rRune = 47f, rInner = 40f, rStar = 38.5f;

        RGBA cDeep   = Hex("#0c2448");
        RGBA cMid    = Hex("#1e6ec7");
        RGBA cCyan   = Hex("#5ce0ff");
        RGBA cBright = Hex("#c7f6ff");
        RGBA cGold   = Hex("#ffdf7e");
        RGBA cWhite  = Hex("#ffffff");

        var frames = new List<PixelBuf>();
        for (int fi = 0; fi < N; fi++) {
            float u = (float)fi / N; // 0..1 seamless loop
            float spinOuter = u * (float)(Math.PI * 2.0 / 6.0); // 12 runes -> 1/6 rev = 2 rune steps seamless
            float spinInner = -u * (float)(Math.PI * 2.0 / 4.0); // 8-point geometry -> 1/4 rev seamless
            float chaseA = u * (float)(Math.PI * 2.0);
            float sheenPos = -1.6f + 3.2f * Clamp01(u / 0.65f);
            float pulse = 0.88f + 0.12f * (float)Math.Sin(u * Math.PI * 4.0);

            var p = new PixelBuf(W, H);

            // Translucent spherical barrier film + Fresnel rim + diagonal crystalline sheen
            for (int y = 0; y < H; y++) {
                for (int x = 0; x < W; x++) {
                    float dx = x - cx, dy = y - cy;
                    float dist = (float)Math.Sqrt(dx * dx + dy * dy);
                    float nd = dist / rOuter;
                    if (nd > 1.15f) continue;

                    // Outer soft arcane aura halo
                    if (nd > 1.0f) {
                        float halo = 1f - (nd - 1.0f) / 0.15f;
                        p.Blend(x, y, cMid, halo * halo * 0.28f * pulse);
                        continue;
                    }

                    // Inner translucent dome film (very clear at center so character stays crisp, luminous toward edge)
                    float fresnel = (float)Math.Pow(nd, 4.2);
                    float diag = (dx - dy) / (rOuter * 1.414f);
                    float sheen = Math.Max(0f, 1f - Math.Abs(diag - sheenPos) / 0.18f);
                    float filmA = 0.04f + 0.30f * fresnel + 0.16f * sheen * (0.35f + 0.65f * nd);
                    // Subtle Bayer-dithered crystal band
                    if (filmA > 0.03f) {
                        RGBA filmCol = sheen > 0.45f ? Lerp(cCyan, cBright, sheen) : Lerp(cMid, cCyan, fresnel);
                        float ditherBoost = (filmA + (Bayer(x, y) - 0.5f) * 0.06f);
                        p.Blend(x, y, filmCol, Clamp01(ditherBoost));
                    }

                    // Double circular arcane ring borders + inner rune channel
                    float dOuter = Math.Abs(dist - rOuter);
                    float dOuter2 = Math.Abs(dist - (rOuter - 2.4f));
                    float dInner = Math.Abs(dist - rInner);
                    float ang = (float)Math.Atan2(dy, dx);
                    bool hot1 = AngleGap(ang, chaseA) < 0.22f || AngleGap(ang, chaseA + (float)Math.PI) < 0.22f;
                    bool hot2 = AngleGap(ang, chaseA) < 0.48f || AngleGap(ang, chaseA + (float)Math.PI) < 0.48f;

                    if (dOuter <= 1.05f) {
                        RGBA rimC = hot1 ? cWhite : (hot2 ? cGold : cBright);
                        p.Blend(x, y, rimC, (1f - dOuter / 1.15f) * 0.96f);
                    } else if (dOuter2 <= 0.75f) {
                        p.Blend(x, y, hot2 ? cBright : cCyan, 0.75f);
                    }

                    if (dInner <= 0.85f) {
                        RGBA inC = hot1 ? cGold : cCyan;
                        p.Blend(x, y, inC, (1f - dInner / 0.95f) * 0.78f);
                    }

                    // Subtle dark rune-channel backing so bright runes pop with crisp contrast
                    if (dist > rInner + 1.0f && dist < rOuter - 3.0f) {
                        p.Blend(x, y, cDeep, 0.22f);
                    }
                }
            }

            // Inner counter-rotating sacred octagram (2 interlocked rotated squares)
            for (int sq = 0; sq < 2; sq++) {
                float baseAng = spinInner + sq * (float)(Math.PI / 4.0);
                for (int k = 0; k < 4; k++) {
                    float a0 = baseAng + k * (float)(Math.PI / 2.0);
                    float a1 = baseAng + (k + 1) * (float)(Math.PI / 2.0);
                    float x0 = cx + (float)Math.Cos(a0) * rStar;
                    float y0 = cy + (float)Math.Sin(a0) * rStar;
                    float x1 = cx + (float)Math.Cos(a1) * rStar;
                    float y1 = cy + (float)Math.Sin(a1) * rStar;
                    p.Line(x0, y0, x1, y1, sq == 0 ? cCyan : cMid, 0.26f, false);
                }
            }

            // 24 geometric degree ticks on outer bezel
            for (int t = 0; t < 24; t++) {
                float a = spinOuter + t * (float)(Math.PI * 2.0 / 24.0);
                bool major = (t % 3 == 0);
                float r0 = rOuter + (major ? 0.5f : 0.3f);
                float r1 = rOuter + (major ? 3.8f : 2.0f);
                bool hot = AngleGap(a, chaseA) < 0.3f || AngleGap(a, chaseA + (float)Math.PI) < 0.3f;
                p.Line(cx + (float)Math.Cos(a) * r0, cy + (float)Math.Sin(a) * r0,
                       cx + (float)Math.Cos(a) * r1, cy + (float)Math.Sin(a) * r1,
                       hot ? cWhite : (major ? cGold : cCyan), major ? 0.95f : 0.7f);
            }

            // 4 golden cardinal diamond clasps on the rim
            for (int k = 0; k < 4; k++) {
                float a = spinInner * 0.0f + k * (float)(Math.PI / 2.0);
                float kx = cx + (float)Math.Cos(a) * rOuter;
                float ky = cy + (float)Math.Sin(a) * rOuter;
                p.SoftGlow(kx, ky, 7f, cGold, 0.35f * pulse);
                p.Sparkle4(kx, ky, 3, cWhite, cGold, 0.95f);
            }

            // 12 ancient runes orbiting around the circular rune band
            for (int k = 0; k < 12; k++) {
                float a = spinOuter + (k + 0.5f) * (float)(Math.PI * 2.0 / 12.0);
                float rx = cx + (float)Math.Cos(a) * rRune;
                float ry = cy + (float)Math.Sin(a) * rRune;
                float gap = Math.Min(AngleGap(a, chaseA), AngleGap(a, chaseA + (float)Math.PI));
                bool flaring = gap < 0.26f;
                bool warm = gap < 0.55f;
                RGBA col = flaring ? cWhite : (warm ? cGold : cBright);
                RGBA edge = flaring ? cGold : cDeep;
                p.SoftGlow(rx, ry, flaring ? 8f : 5f, flaring ? cGold : cCyan, flaring ? 0.48f : 0.20f);
                // Orient each rune tangentially around the circle
                p.DrawRune(k, rx, ry, a + (float)(Math.PI * 0.5), col, edge, 0.98f, 1.0f);
            }

            // Two chasing energy orbs riding the outer rim
            for (int s = 0; s < 2; s++) {
                float a = chaseA + s * (float)Math.PI;
                float sx = cx + (float)Math.Cos(a) * rOuter;
                float sy = cy + (float)Math.Sin(a) * rOuter;
                p.SoftGlow(sx, sy, 9f, cGold, 0.45f);
                p.Sparkle4(sx, sy, 4, cWhite, cGold, 1.0f);
            }

            // Orbiting twinkling arcane motes inside the barrier
            for (int m = 0; m < 8; m++) {
                float phase = (u + m * 0.125f) % 1f;
                float ma = m * 2.399f + phase * 1.4f;
                float mr = 18f + (m % 3) * 8f;
                float mx = cx + (float)Math.Cos(ma) * mr;
                float my = cy + (float)Math.Sin(ma) * mr - phase * 14f + 7f;
                float tw = (float)Math.Sin(phase * Math.PI);
                if (tw > 0.15f) {
                    p.Sparkle4(mx, my, tw > 0.65f ? 2 : 1, cWhite, cCyan, tw * 0.85f);
                }
            }

            frames.Add(p);
        }
        SaveSheetAndMeta(Path.Combine(fxRoot, "rune-shield"), "rune-shield", "arcane/rune-shield", "Ancient Rune Shield", frames, 24, true, 64, 64);
    }

    // 2. Top-Down Circular Ancient Rune Ground Circle (128x128, 24f loop @ 24fps, lies flat on floor)
    public static void GenerateRuneGroundCircle(string fxRoot) {
        int W = 128, H = 128, N = 24;
        float cx = 64f, cy = 64f;
        float rOuter = 56f, rRune = 47f, rInner = 37f, rCore = 19f;

        RGBA cDeep   = Hex("#0b1d3d");
        RGBA cMid    = Hex("#1c5fb8");
        RGBA cCyan   = Hex("#4fd8ff");
        RGBA cBright = Hex("#cdf7ff");
        RGBA cGold   = Hex("#ffd970");
        RGBA cWhite  = Hex("#ffffff");

        var frames = new List<PixelBuf>();
        for (int fi = 0; fi < N; fi++) {
            float u = (float)fi / N;
            float spinCW = u * (float)(Math.PI * 2.0 / 6.0);
            float spinCCW = -u * (float)(Math.PI * 2.0 / 4.0);
            float chase = u * (float)(Math.PI * 2.0);
            float pulse = 0.85f + 0.15f * (float)Math.Sin(u * Math.PI * 4.0);

            var p = new PixelBuf(W, H);

            // Soft circular floor magic pool
            p.SoftGlow(cx, cy, rOuter * 1.05f, cMid, 0.24f * pulse);
            p.SoftGlow(cx, cy, rInner * 0.9f, cCyan, 0.16f * pulse);

            // Concentric arcane rings
            for (int y = 0; y < H; y++) {
                for (int x = 0; x < W; x++) {
                    float dx = x - cx, dy = y - cy;
                    float dist = (float)Math.Sqrt(dx * dx + dy * dy);
                    if (dist > rOuter + 4f) continue;
                    float ang = (float)Math.Atan2(dy, dx);
                    bool hot = AngleGap(ang, chase) < 0.24f || AngleGap(ang, chase + (float)Math.PI) < 0.24f;

                    float d1 = Math.Abs(dist - rOuter);
                    float d2 = Math.Abs(dist - (rOuter - 3.0f));
                    float d3 = Math.Abs(dist - rInner);
                    float d4 = Math.Abs(dist - rCore);

                    if (d1 <= 1.15f) p.Blend(x, y, hot ? cWhite : cGold, (1f - d1 / 1.25f) * 0.95f);
                    if (d2 <= 0.85f) p.Blend(x, y, hot ? cBright : cCyan, 0.80f);
                    if (d3 <= 1.0f) p.Blend(x, y, hot ? cGold : cCyan, (1f - d3 / 1.1f) * 0.90f);
                    if (d4 <= 0.85f) p.Blend(x, y, cBright, 0.65f * pulse);
                }
            }

            // Counter-rotating hexagram / 8-point arcane seal inside rInner
            for (int sq = 0; sq < 2; sq++) {
                float bA = spinCCW + sq * (float)(Math.PI / 4.0);
                for (int k = 0; k < 4; k++) {
                    float a0 = bA + k * (float)(Math.PI / 2.0);
                    float a1 = bA + (k + 1) * (float)(Math.PI / 2.0);
                    p.Line(cx + (float)Math.Cos(a0) * rInner, cy + (float)Math.Sin(a0) * rInner,
                           cx + (float)Math.Cos(a1) * rInner, cy + (float)Math.Sin(a1) * rInner,
                           sq == 0 ? cCyan : cGold, 0.68f);
                }
            }

            // 8 radial compass spokes from core to inner ring
            for (int k = 0; k < 8; k++) {
                float a = spinCW + k * (float)(Math.PI / 4.0);
                p.Line(cx + (float)Math.Cos(a) * rCore, cy + (float)Math.Sin(a) * rCore,
                       cx + (float)Math.Cos(a) * rInner, cy + (float)Math.Sin(a) * rInner,
                       cCyan, 0.45f);
            }

            // 12 ancient runes along the floor ring
            for (int k = 0; k < 12; k++) {
                float a = spinCW + (k + 0.5f) * (float)(Math.PI * 2.0 / 12.0);
                float rx = cx + (float)Math.Cos(a) * rRune;
                float ry = cy + (float)Math.Sin(a) * rRune;
                bool hot = AngleGap(a, chase) < 0.28f || AngleGap(a, chase + (float)Math.PI) < 0.28f;
                p.SoftGlow(rx, ry, hot ? 7f : 4f, hot ? cGold : cCyan, hot ? 0.50f : 0.22f);
                p.DrawRune(k, rx, ry, a + (float)(Math.PI * 0.5), hot ? cWhite : cGold, cDeep, 0.96f, 1.0f);
            }

            // Two bright floor sparks chasing the perimeter
            for (int s = 0; s < 2; s++) {
                float a = chase + s * (float)Math.PI;
                p.Sparkle4(cx + (float)Math.Cos(a) * rOuter, cy + (float)Math.Sin(a) * rOuter, 3, cWhite, cGold, 1.0f);
            }

            frames.Add(p);
        }
        SaveSheetAndMeta(Path.Combine(fxRoot, "rune-ground"), "rune-ground", "arcane/rune-ground", "Ancient Rune Ground Circle", frames, 24, true, 64, 64);
    }

    // 3. Perfect Defend Golden-Arcane Repulse Shockwave (160x160, 20f one-shot @ 30fps)
    public static void GeneratePerfectRepulse(string fxRoot) {
        int W = 160, H = 160, N = 20;
        float cx = 80f, cy = 80f;

        RGBA cGoldDark = Hex("#8a4b08");
        RGBA cGold     = Hex("#ffcb47");
        RGBA cCyan     = Hex("#66f0ff");
        RGBA cWarm     = Hex("#fff1a8");
        RGBA cWhite    = Hex("#ffffff");

        var frames = new List<PixelBuf>();
        for (int fi = 0; fi < N; fi++) {
            float u = (float)fi / (N - 1); // 0..1
            float easeOut = 1f - (float)Math.Pow(1f - u, 2.6);
            float fade = 1f - Smoothstep(0.55f, 1.0f, u);
            float rShock = 14f + easeOut * 60f;
            float rShock2 = 10f + (float)Math.Pow(u, 0.72) * 50f;
            var p = new PixelBuf(W, H);

            // Opening white-gold flash core
            if (u < 0.32f) {
                float fl = 1f - u / 0.32f;
                p.SoftGlow(cx, cy, 38f * (0.5f + 0.5f * fl), cWhite, fl * 0.85f);
                p.SoftGlow(cx, cy, 52f, cGold, fl * 0.55f);
            }

            // Primary expanding golden-white rune shockwave ring + secondary cyan trailing ring
            float thickness = 4.2f * (1f - u * 0.72f);
            for (int y = 0; y < H; y++) {
                for (int x = 0; x < W; x++) {
                    float dx = x - cx, dy = y - cy;
                    float dist = (float)Math.Sqrt(dx * dx + dy * dy);
                    float d1 = Math.Abs(dist - rShock);
                    if (d1 <= thickness) {
                        float k = (1f - d1 / thickness) * fade;
                        RGBA col = d1 < thickness * 0.4f ? cWhite : Lerp(cWarm, cGold, u);
                        p.Blend(x, y, col, k);
                    }
                    float d2 = Math.Abs(dist - rShock2);
                    if (d2 <= 2.2f && u > 0.08f) {
                        float k2 = (1f - d2 / 2.2f) * fade * 0.85f;
                        p.Blend(x, y, cCyan, k2);
                    }
                }
            }

            // Radial repulse speed rays
            for (int r = 0; r < 16; r++) {
                float a = r * (float)(Math.PI * 2.0 / 16.0) + u * 0.25f;
                float r0 = Math.Max(8f, rShock - 16f * (1f - u * 0.5f));
                float r1 = rShock + 4f * (1f - u);
                RGBA rc = (r % 2 == 0) ? cWhite : cGold;
                p.Line(cx + (float)Math.Cos(a) * r0, cy + (float)Math.Sin(a) * r0,
                       cx + (float)Math.Cos(a) * r1, cy + (float)Math.Sin(a) * r1,
                       rc, fade * 0.75f);
            }

            // 8 glowing ancient runes flung radially outward by the shockwave
            for (int k = 0; k < 8; k++) {
                float a = k * (float)(Math.PI * 2.0 / 8.0) + 0.35f + u * 0.55f;
                float rr = 18f + easeOut * 54f;
                float rx = cx + (float)Math.Cos(a) * rr;
                float ry = cy + (float)Math.Sin(a) * rr;
                float ra = fade * (u < 0.1f ? u / 0.1f : 1f);
                if (ra > 0.05f) {
                    p.SoftGlow(rx, ry, 8f, k % 2 == 0 ? cGold : cCyan, ra * 0.45f);
                    p.DrawRune(k * 2, rx, ry, a + (float)(Math.PI * 0.5), u < 0.25f ? cWhite : (k % 2 == 0 ? cWarm : cCyan), cGoldDark, ra, 1.15f);
                }
            }

            // Center 4-point star flare early
            if (u < 0.45f) {
                float sf = 1f - u / 0.45f;
                p.Sparkle4(cx, cy, (int)(18 * sf + 3), cWhite, cGold, sf);
            }

            frames.Add(p);
        }
        SaveSheetAndMeta(Path.Combine(fxRoot, "rune-shield-perfect"), "rune-shield-perfect", "arcane/rune-shield-perfect", "Perfect Defend Rune Repulse", frames, 30, false, 80, 80);
    }

    // 4. Guard Break Shatter (128x128, 18f one-shot @ 24fps)
    public static void GenerateShieldBreak(string fxRoot) {
        int W = 128, H = 128, N = 18;
        float cx = 64f, cy = 64f;

        RGBA cDark  = Hex("#2b122b");
        RGBA cAmber = Hex("#ff8a3d");
        RGBA cCyan  = Hex("#62d8ff");
        RGBA cWhite = Hex("#ffffff");

        var frames = new List<PixelBuf>();
        for (int fi = 0; fi < N; fi++) {
            float u = (float)fi / (N - 1);
            float fade = 1f - Smoothstep(0.45f, 1.0f, u);
            var p = new PixelBuf(W, H);

            // Early cracking dome flash with jagged fracture lines
            if (u < 0.30f) {
                float fl = 1f - u / 0.30f;
                p.SoftGlow(cx, cy, 44f, cAmber, fl * 0.42f);
                for (int y = 0; y < H; y++) {
                    for (int x = 0; x < W; x++) {
                        float dx = x - cx, dy = y - cy;
                        float d = (float)Math.Sqrt(dx * dx + dy * dy);
                        float ang = (float)Math.Atan2(dy, dx);
                        // Broken arc gaps appearing as shield cracks apart
                        float seg = (float)Math.Abs(Math.Sin(ang * 3.0 + 0.4));
                        if (Math.Abs(d - 49f) <= 2.4f && seg > u * 1.8f) {
                            p.Blend(x, y, Lerp(cAmber, cWhite, fl), fl * 0.92f);
                        }
                    }
                }
                // Jagged fracture arcs across the breaking barrier
                for (int c = 0; c < 6; c++) {
                    float a = c * (float)(Math.PI * 2.0 / 6.0) + 0.32f;
                    float px = cx + (float)Math.Cos(a) * 10f;
                    float py = cy + (float)Math.Sin(a) * 10f;
                    for (int seg = 1; seg <= 3; seg++) {
                        float rSeg = 10f + seg * 13f;
                        float jitter = (seg % 2 == 0 ? -0.18f : 0.18f) * (c % 2 == 0 ? 1f : -1f);
                        float nx = cx + (float)Math.Cos(a + jitter) * rSeg;
                        float ny = cy + (float)Math.Sin(a + jitter) * rSeg;
                        p.Line(px, py, nx, ny, seg == 1 ? cWhite : cAmber, fl * 0.95f);
                        px = nx; py = ny;
                    }
                }
            }

            // 12 shattering arcane shards & broken runes flying outward and falling
            for (int k = 0; k < 12; k++) {
                float a = k * (float)(Math.PI * 2.0 / 12.0) + 0.15f;
                float speed = 14f + (k % 3) * 8f;
                float dist = 34f + u * speed;
                float sx = cx + (float)Math.Cos(a) * dist;
                float sy = cy + (float)Math.Sin(a) * dist + u * u * 16f;
                float rot = a + u * (k % 2 == 0 ? 2.6f : -2.6f);
                RGBA col = (k % 3 == 0) ? cAmber : cCyan;

                // Angular shard diamond
                float sz = 4.2f * (1f - u * 0.45f);
                float dx1 = (float)Math.Cos(rot) * sz, dy1 = (float)Math.Sin(rot) * sz;
                float dx2 = -(float)Math.Sin(rot) * sz * 0.55f, dy2 = (float)Math.Cos(rot) * sz * 0.55f;
                p.Line(sx - dx1, sy - dy1, sx + dx2, sy + dy2, col, fade);
                p.Line(sx + dx2, sy + dy2, sx + dx1, sy + dy1, cWhite, fade);
                p.Line(sx + dx1, sy + dy1, sx - dx2, sy - dy2, col, fade);
                p.Line(sx - dx2, sy - dy2, sx - dx1, sy - dy1, cAmber, fade * 0.85f);

                if (k % 2 == 0) {
                    p.DrawRune(k, sx, sy - 4f, rot, col, cDark, fade * 0.85f, 0.85f);
                }
            }

            frames.Add(p);
        }
        SaveSheetAndMeta(Path.Combine(fxRoot, "rune-shield-break"), "rune-shield-break", "arcane/rune-shield-break", "Rune Shield Guard Break", frames, 24, false, 64, 64);
    }

    // 5. Crisp 64x64 Pixel-Art HUD Icon (action_defend.png): Ancient Rune Circular Shield Emblem
    public static void GenerateHudIcon(string iconPath) {
        int G = 32;
        int scale = 2;
        var p = new PixelBuf(G, G);
        float cx = 15.5f, cy = 15.5f;

        RGBA cBg     = Hex("#12192e");
        RGBA cRimD   = Hex("#7a5524");
        RGBA cGold   = Hex("#f2c86b");
        RGBA cGoldHi = Hex("#fff2b8");
        RGBA cCyanD  = Hex("#1b62a8");
        RGBA cCyan   = Hex("#59ddff");
        RGBA cWhite  = Hex("#ffffff");

        // Circular arcane barrier medallion
        for (int y = 0; y < G; y++) {
            for (int x = 0; x < G; x++) {
                float d = (float)Math.Sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
                if (d > 14.5f) continue;
                if (d >= 12.6f) {
                    p.Blend(x, y, d > 13.7f ? cRimD : cGold, 1f);
                } else if (d >= 10.6f) {
                    p.Blend(x, y, cBg, 0.95f);
                } else if (d >= 9.3f) {
                    p.Blend(x, y, cCyan, 0.95f);
                } else {
                    float f = Clamp01(d / 9.3f);
                    p.Blend(x, y, Lerp(cBg, cCyanD, f * 0.85f), 0.92f);
                }
            }
        }

        // Inner diamond magic ward
        p.Line(cx, cy - 7.5f, cx + 7.5f, cy, cCyan, 0.95f);
        p.Line(cx + 7.5f, cy, cx, cy + 7.5f, cCyan, 0.95f);
        p.Line(cx, cy + 7.5f, cx - 7.5f, cy, cCyan, 0.95f);
        p.Line(cx - 7.5f, cy, cx, cy - 7.5f, cCyan, 0.95f);

        // Center ancient rune emblem
        p.DrawRune(10, cx, cy, 0f, cWhite, cCyanD, 1f, 1f);

        // 8 golden rune pips around the outer ring
        for (int k = 0; k < 8; k++) {
            float a = k * (float)(Math.PI / 4.0);
            int rx = (int)Math.Round(cx + Math.Cos(a) * 11.6f);
            int ry = (int)Math.Round(cy + Math.Sin(a) * 11.6f);
            p.Blend(rx, ry, k % 2 == 0 ? cGoldHi : cCyan, 1f);
        }

        // Cardinal gold clasps
        p.Sparkle4(cx, cy - 13.2f, 1, cWhite, cGold, 1f);
        p.Sparkle4(cx, cy + 13.2f, 1, cWhite, cGold, 1f);
        p.Sparkle4(cx - 13.2f, cy, 1, cWhite, cGold, 1f);
        p.Sparkle4(cx + 13.2f, cy, 1, cWhite, cGold, 1f);

        Directory.CreateDirectory(Path.GetDirectoryName(iconPath));
        using (Bitmap outBmp = new Bitmap(G * scale, G * scale, PixelFormat.Format32bppArgb)) {
            for (int y = 0; y < G; y++) {
                for (int x = 0; x < G; x++) {
                    int idx = y * G + x;
                    int a = (int)Math.Round(Clamp01(p.A[idx]) * 255f);
                    if (a <= 0) continue;
                    Color c = Color.FromArgb(a,
                        (int)Math.Round(Clamp01(p.R[idx]) * 255f),
                        (int)Math.Round(Clamp01(p.G[idx]) * 255f),
                        (int)Math.Round(Clamp01(p.B[idx]) * 255f));
                    for (int sy = 0; sy < scale; sy++)
                        for (int sx = 0; sx < scale; sx++)
                            outBmp.SetPixel(x * scale + sx, y * scale + sy, c);
                }
            }
            outBmp.Save(iconPath, ImageFormat.Png);
        }
    }
}
'@

Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing
[DefendRuneAssetGen]::GenerateRuneShieldDome($fxRoot)
[DefendRuneAssetGen]::GenerateRuneGroundCircle($fxRoot)
[DefendRuneAssetGen]::GeneratePerfectRepulse($fxRoot)
[DefendRuneAssetGen]::GenerateShieldBreak($fxRoot)
[DefendRuneAssetGen]::GenerateHudIcon($iconOut)
Write-Output "Generated all Defend ancient rune shield assets successfully!"
