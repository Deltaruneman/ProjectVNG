param()
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$outDir = Join-Path $root 'assets\effects\pixelfx\ice\frost-nova'

$code = @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Globalization;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

public static class IceFrostNovaGen {
    private static readonly float[] BAYER = {
         0.5f/16f,  8.5f/16f,  2.5f/16f, 10.5f/16f,
        12.5f/16f,  4.5f/16f, 14.5f/16f,  6.5f/16f,
         3.5f/16f, 11.5f/16f,  1.5f/16f,  9.5f/16f,
        15.5f/16f,  7.5f/16f, 13.5f/16f,  5.5f/16f
    };

    private const float TAU      = (float)(Math.PI * 2.0);
    private const float CHARGE   = 0.24f;
    private const float SPREAD   = 0.52f;
    private const float HOLD     = 1.68f;
    private const float MELT     = 0.62f;
    private const float DURATION = 2.88f;
    private const int FPS        = 24;
    private const int W          = 288;
    private const int H          = 288;
    private const int OX         = 144;
    private const int OY         = 144;
    // True 1:1 circular top-down art (SY=1.0) so the 3D ground AnimatedSprite3D
    // tilted -90 deg on X applies the exact 3D map perspective automatically.
    private const float REACH    = 98f;
    private const float SY       = 1.00f;

    private struct RGB {
        public float R, G, B;
        public RGB(float r, float g, float b) { R = r; G = g; B = b; }
    }

    private static RGB Hex(string h) {
        if (h.StartsWith("#")) h = h.Substring(1);
        int r = Convert.ToInt32(h.Substring(0, 2), 16);
        int g = Convert.ToInt32(h.Substring(2, 2), 16);
        int b = Convert.ToInt32(h.Substring(4, 2), 16);
        return new RGB(r / 255f, g / 255f, b / 255f);
    }

    private static RGB Scale(RGB c, float k) { return new RGB(Clamp01(c.R * k), Clamp01(c.G * k), Clamp01(c.B * k)); }
    private static readonly RGB WHITE = new RGB(1f, 1f, 1f);

    private static float Clamp01(float v) { return v < 0f ? 0f : (v > 1f ? 1f : v); }
    private static float Smooth(float e0, float e1, float x) {
        float t = Clamp01((x - e0) / (e1 - e0));
        return t * t * (3f - 2f * t);
    }
    private static float OutBack(float t, float s) {
        float u = t - 1f;
        return 1f + (s + 1f) * u * u * u + s * u * u;
    }

    private sealed class Rng {
        private uint s;
        public Rng(uint seed) { s = seed == 0 ? 1u : seed; }
        public float Next() {
            uint x = s;
            x ^= x << 13;
            x ^= x >> 17;
            x ^= x << 5;
            s = x;
            return (x & 0x00FFFFFFu) / 16777216f;
        }
        public float Range(float a, float b) { return a + (b - a) * Next(); }
        public bool Chance(float p) { return Next() < p; }
        public T Pick<T>(IList<T> arr) { return arr[(int)(Next() * arr.Count) % arr.Count]; }
    }

    // Two-buffer pixelfx painter: crisp color buffer + additive light buffer.
    private sealed class FrameBuf {
        public readonly int W, H, Ox, Oy;
        public readonly float[] CR, CG, CB, CA;
        public readonly float[] LR, LG, LB;

        public FrameBuf(int w, int h, int ox, int oy) {
            W = w; H = h; Ox = ox; Oy = oy;
            int n = w * h;
            CR = new float[n]; CG = new float[n]; CB = new float[n]; CA = new float[n];
            LR = new float[n]; LG = new float[n]; LB = new float[n];
        }

        private static float Bayer(int x, int y) { return BAYER[((y & 3) << 2) | (x & 3)]; }

        public void Px(float lx, float ly, RGB c) {
            int x = (int)Math.Floor(lx + Ox);
            int y = (int)Math.Floor(ly + Oy);
            if (x < 0 || y < 0 || x >= W || y >= H) return;
            int i = y * W + x;
            CR[i] = c.R; CG[i] = c.G; CB[i] = c.B; CA[i] = 1f;
        }

        public void Dot(float lx, float ly, RGB c, float a) {
            if (a <= 0f) return;
            int x = (int)Math.Floor(lx + Ox);
            int y = (int)Math.Floor(ly + Oy);
            if (x < 0 || y < 0 || x >= W || y >= H) return;
            if (a < 1f && a <= Bayer(x, y)) return;
            int i = y * W + x;
            CR[i] = c.R; CG[i] = c.G; CB[i] = c.B; CA[i] = 1f;
        }

        public void Blend(float lx, float ly, RGB c, float a) {
            float sa = Clamp01(a);
            if (sa <= 0.002f) return;
            int x = (int)Math.Floor(lx + Ox);
            int y = (int)Math.Floor(ly + Oy);
            if (x < 0 || y < 0 || x >= W || y >= H) return;
            int i = y * W + x;
            float da = CA[i];
            float outA = sa + da * (1f - sa);
            if (outA <= 0.0001f) return;
            CR[i] = (c.R * sa + CR[i] * da * (1f - sa)) / outA;
            CG[i] = (c.G * sa + CG[i] * da * (1f - sa)) / outA;
            CB[i] = (c.B * sa + CB[i] * da * (1f - sa)) / outA;
            CA[i] = outA;
        }

        public void Disc(float cx, float cy, float r, RGB c, float a) {
            if (r <= 0.2f || a <= 0.002f) return;
            int x0 = (int)Math.Floor(cx - r);
            int x1 = (int)Math.Ceiling(cx + r);
            int y0 = (int)Math.Floor(cy - r);
            int y1 = (int)Math.Ceiling(cy + r);
            for (int py = y0; py <= y1; py++) {
                for (int px = x0; px <= x1; px++) {
                    float d = (float)Math.Sqrt((px + 0.5f - cx) * (px + 0.5f - cx) + (py + 0.5f - cy) * (py + 0.5f - cy)) / r;
                    if (d >= 1f) continue;
                    Blend(px, py, c, a * (1f - d * d));
                }
            }
        }

        public void Glow(float cx, float cy, float r, RGB c, float k) {
            if (r <= 0.5f || k <= 0.002f) return;
            int x0 = Math.Max(0, (int)Math.Floor(cx + Ox - r));
            int x1 = Math.Min(W - 1, (int)Math.Ceiling(cx + Ox + r));
            int y0 = Math.Max(0, (int)Math.Floor(cy + Oy - r));
            int y1 = Math.Min(H - 1, (int)Math.Ceiling(cy + Oy + r));
            float gx = cx + Ox, gy = cy + Oy;
            for (int y = y0; y <= y1; y++) {
                float dy = (y + 0.5f - gy) / r;
                for (int x = x0; x <= x1; x++) {
                    float dx = (x + 0.5f - gx) / r;
                    float d2 = dx * dx + dy * dy;
                    if (d2 >= 1f) continue;
                    float f = 1f - d2;
                    float w = f * f * k;
                    int i = y * W + x;
                    LR[i] += c.R * w;
                    LG[i] += c.G * w;
                    LB[i] += c.B * w;
                }
            }
        }

        public byte[] CompositeRGBA() {
            byte[] rgba = new byte[W * H * 4];
            for (int i = 0; i < W * H; i++) {
                float a = Clamp01(CA[i]);
                float lr = LR[i], lg = LG[i], lb = LB[i];
                float lmax = Math.Max(lr, Math.Max(lg, lb));
                float outA = Clamp01(a + lmax * (1f - a * 0.65f));
                if (outA <= 0.002f) continue;
                float pr = CR[i] * a + lr;
                float pg = CG[i] * a + lg;
                float pb = CB[i] * a + lb;
                float r = Clamp01(pr / Math.Max(outA, 0.001f));
                float g = Clamp01(pg / Math.Max(outA, 0.001f));
                float b = Clamp01(pb / Math.Max(outA, 0.001f));
                int o = i * 4;
                rgba[o]     = (byte)Math.Round(r * 255f);
                rgba[o + 1] = (byte)Math.Round(g * 255f);
                rgba[o + 2] = (byte)Math.Round(b * 255f);
                rgba[o + 3] = (byte)Math.Round(outA * 255f);
            }
            return rgba;
        }
    }

    private sealed class RadialPart {
        public float OffR, OffT; // radial & tangential offset from site base
        public float AngOff;     // angle offset relative to site outward radial angle
        public float Len, HalfW;
    }

    private sealed class CrystalSite {
        public float Ang, D, X, Y, Len, T0, Phase;
        public bool Up;
        public List<RadialPart> Parts = new List<RadialPart>();
    }

    private sealed class CrackSeg {
        public float X0, Y0, X1, Y1, R0, R1, Thick;
    }

    private sealed class RimTuft { public float Ang, R, Len; public bool Bright; }

    private sealed class Particle {
        public int Kind; // 0=STREAK, 1=VAPOUR, 2=FLAKE, 3=STAR
        public float X, Y, Vx, Vy, Life, Max, Size, Seed;
        public RGB Col;
    }

    private sealed class Shard {
        public float X, Y, Vx, Vy, A, Va, S, Life, Max;
        public RGB Col;
    }

    private sealed class LightItem {
        public float X, Y, R, K, Life, Max;
        public RGB Col;
    }

    private static void DrawSparkle(FrameBuf p, float x, float y, float arm, RGB c, RGB tip, float k) {
        int n = (int)Math.Round(arm);
        if (n < 1) return;
        float X = (float)Math.Floor(x), Y = (float)Math.Floor(y);
        int[,] cross = { {1,0}, {-1,0}, {0,1}, {0,-1} };
        int[,] diag  = { {1,1}, {-1,1}, {1,-1}, {-1,-1} };
        for (int d = 1; d <= n; d++) {
            RGB cc = d > n * 0.6f ? tip : c;
            for (int j = 0; j < 4; j++) p.Px(X + cross[j,0] * d, Y + cross[j,1] * d, cc);
        }
        if (n >= 3) for (int j = 0; j < 4; j++) p.Px(X + diag[j,0], Y + diag[j,1], c);
        if (n >= 6) for (int j = 0; j < 4; j++) p.Px(X + diag[j,0] * 2, Y + diag[j,1] * 2, tip);
        p.Px(X, Y, WHITE);
        p.Glow(x, y, 4f + n * 2f, c, k);
    }

    private static void DrawFlare(FrameBuf p, float x, float y, float L, float k, RGB[] C) {
        if (L < 1f) return;
        int n = C.Length;
        for (int i = 0; i < 8; i++) {
            float an = i * (float)Math.PI / 4f;
            float len = (i % 4 == 0) ? L : ((i % 2 == 0) ? L * 0.6f : L * 0.32f);
            float ca = (float)Math.Cos(an), sa = (float)Math.Sin(an);
            for (float d = 0f; d <= len; d += 0.5f) {
                float u = d / len;
                RGB col = u < 0.35f ? WHITE : (u < 0.7f ? C[n - 2] : C[n - 3]);
                p.Dot(x + ca * d, y + sa * d, col, u < 0.6f ? 1f : k * 1.5f * (1f - u) + 0.2f);
            }
        }
    }

    private static void DrawSnowflake(FrameBuf p, RGB[] C, float x, float y, float L, float spin, float k) {
        if (L < 0.8f) return;
        for (int i = 0; i < 6; i++) {
            float a = spin + i * TAU / 6f;
            float ca = (float)Math.Cos(a), sa = (float)Math.Sin(a);
            for (float d = 0f; d <= L; d += 0.5f) {
                p.Dot(x + ca * d, y + sa * d, d < L * 0.4f ? WHITE : C[6], k + 0.2f);
            }
            if (L > 3f) {
                foreach (int s in new[] { -1, 1 }) {
                    float bx = x + ca * L * 0.58f, by = y + sa * L * 0.58f;
                    float ba = a + s * 0.9f;
                    for (float d = 0f; d <= L * 0.36f; d += 0.5f) {
                        p.Dot(bx + (float)Math.Cos(ba) * d, by + (float)Math.Sin(ba) * d, C[5], k);
                    }
                }
            }
        }
        p.Px(x, y, WHITE);
        p.Glow(x, y, 11f + L * 2.8f, C[5], 0.34f + 0.45f * k);
    }

    // Crisp 1:1 circular frost band with optional patchy melt dissolution.
    private static void DrawBand(FrameBuf p, float cx, float cy, float r, float th, float k, RGB[] R, bool hot, bool organicMelt) {
        if (r <= 0f || k <= 0.004f) return;
        int n = R.Length;
        int m = (int)Math.Ceiling(r * TAU * 1.5f);
        for (int j = 0; j < m; j++) {
            float ang = (float)j / m * TAU;
            float ca = (float)Math.Cos(ang), sa = (float)Math.Sin(ang);
            float ripple = organicMelt
                ? 1f + 0.20f * (float)Math.Sin(ang * 12f + 0.3f) + 0.14f * (float)Math.Cos(ang * 18f - 0.7f)
                : 1f;
            float fadePatch = (organicMelt && k < 0.62f)
                ? Clamp01((k * 1.55f) - 0.35f * (0.5f + 0.5f * (float)Math.Sin(ang * 6f + 1.1f) * (float)Math.Cos(ang * 11f)))
                : k;
            if (fadePatch <= 0.01f) continue;
            float localTh = Math.Max(1.2f, th * ripple);
            for (float o = localTh; o >= 0f; o -= 0.5f) {
                float u = o / localTh;
                RGB c = u < 0.18f ? (hot ? WHITE : R[n - 1])
                      : u < 0.44f ? R[n - 2]
                      : u < 0.74f ? R[n - 3]
                      : R[n - 4];
                float alpha = fadePatch * (u < 0.35f ? 1f : (1.1f - u));
                if (fadePatch < 0.55f) {
                    p.Blend(cx + ca * (r - o), cy + sa * (r - o), c, alpha * 0.80f);
                } else {
                    p.Dot(cx + ca * (r - o), cy + sa * (r - o), c, alpha);
                }
            }
        }
    }

    // Top-down radially oriented faceted ice crystal spire (base at bx,by; points outward along ang).
    // Shaded consistently with a top-left global light vector so all 360-degree crystals read as 3D facets.
    private static void DrawRadialCrystal(FrameBuf p, float bx, float by, float ang, float len, float halfW, RGB[] R, float a, bool white, float glint) {
        if (len < 2.0f || halfW < 0.9f || a <= 0.02f) return;
        int n = R.Length;
        Func<int, RGB> colAt = (idx) => R[Math.Max(0, n - 1 - idx)];
        float ca = (float)Math.Cos(ang), sa = (float)Math.Sin(ang);
        // Perpendicular tangent vector (+v side)
        float tx = -sa, ty = ca;
        // Decide which side (+v or -v) faces top-left light (-0.707, -0.707)
        float lightDot = tx * (-0.7071f) + ty * (-0.7071f);
        float litSign = (lightDot >= 0f) ? 1f : -1f;

        // Taper profile: widest near u=0.18 (faceted prism base), tapering sharply to needle tip at u=1.0
        Func<float, float> widthAt = (u) => {
            if (u < 0f || u > 1f) return -1f;
            if (u < 0.18f) return halfW * (0.62f + 0.38f * (u / 0.18f));
            return halfW * (1f - (u - 0.18f) / 0.82f);
        };

        Func<int, int, bool> inside = (px, py) => {
            float dx = (px + 0.5f) - bx;
            float dy = (py + 0.5f) - by;
            float along = dx * ca + dy * sa;
            float u = along / len;
            if (u < 0f || u > 1f) return false;
            float perp = dx * tx + dy * ty;
            return Math.Abs(perp) <= widthAt(u) + 0.35f;
        };

        float pad = halfW + 3f;
        float ex = bx + ca * len, ey = by + sa * len;
        int x0 = (int)Math.Floor(Math.Min(bx, ex) - pad);
        int x1 = (int)Math.Ceiling(Math.Max(bx, ex) + pad);
        int y0 = (int)Math.Floor(Math.Min(by, ey) - pad);
        int y1 = (int)Math.Ceiling(Math.Max(by, ey) + pad);

        for (int py = y0; py <= y1; py++) {
            for (int px = x0; px <= x1; px++) {
                if (!inside(px, py)) {
                    if (inside(px - 1, py) || inside(px + 1, py) || inside(px, py - 1) || inside(px, py + 1)) {
                        p.Dot(px, py, R[0], a);
                    }
                    continue;
                }
                if (white) {
                    p.Dot(px, py, WHITE, a);
                    continue;
                }
                float dx = (px + 0.5f) - bx;
                float dy = (py + 0.5f) - by;
                float u = Clamp01((dx * ca + dy * sa) / len);
                float perp = dx * tx + dy * ty;
                float hw = Math.Max(0.4f, widthAt(u));
                float vNorm = perp / hw; // -1..+1
                bool onLitFace = (vNorm * litSign) >= 0f;
                float absV = Math.Abs(vNorm);

                RGB col;
                if (u > 0.88f) {
                    col = WHITE;
                } else if (absV < 0.17f) {
                    col = (u > 0.55f) ? WHITE : colAt(1);
                } else if (onLitFace) {
                    if (absV > 0.78f) col = colAt(1);
                    else col = (u > 0.45f) ? colAt(2) : colAt(3);
                } else {
                    if (absV > 0.76f) col = colAt(Math.Min(n - 2, 6));
                    else col = (u > 0.45f) ? colAt(4) : colAt(5);
                }

                // Sweeping specular glint along the lit facet & ridge.
                if (glint >= 0f && (onLitFace || absV < 0.25f)) {
                    float g = Math.Abs(u - glint);
                    if (g < 0.06f) col = WHITE;
                    else if (g < 0.12f) col = colAt(1);
                }
                p.Dot(px, py, col, a);
            }
        }
    }

    private static void DrawCrackSeg(FrameBuf p, CrackSeg seg, float fr, RGB[] C, float alpha) {
        if (fr <= seg.R0 || alpha <= 0.01f) return;
        float clip = Clamp01((fr - seg.R0) / Math.Max(1f, seg.R1 - seg.R0));
        float ex = seg.X0 + (seg.X1 - seg.X0) * clip;
        float ey = seg.Y0 + (seg.Y1 - seg.Y0) * clip;
        int steps = Math.Max(1, (int)Math.Ceiling(Math.Sqrt((ex - seg.X0) * (ex - seg.X0) + (ey - seg.Y0) * (ey - seg.Y0)) * 1.45));
        for (int s = 0; s <= steps; s++) {
            float u = (float)s / steps;
            float px = seg.X0 + (ex - seg.X0) * u;
            float py = seg.Y0 + (ey - seg.Y0) * u;
            float radial = seg.R0 + (seg.R1 - seg.R0) * clip * u;
            bool fresh = (fr - radial) < 6f;
            RGB col = fresh ? WHITE : (radial < 38f ? C[6] : C[4]);
            float a = alpha * (fresh ? 0.95f : 0.65f);
            p.Blend(px, py, col, a);
            if (seg.Thick > 1.2f && s % 2 == 0) {
                p.Blend(px + 1f, py + 1f, C[3], a * 0.50f);
            }
        }
    }

    private static float FrontRadius(float t) {
        if (t < CHARGE) return 0f;
        float u = Clamp01((t - CHARGE) / SPREAD);
        float inv = 1f - u;
        return REACH * (1f - inv * inv * inv);
    }

    private static float ReachedAt(float d) {
        float ratio = Math.Min(1f, d / REACH);
        return CHARGE + SPREAD * (1f - (float)Math.Pow(1.0 - ratio, 1.0 / 3.0));
    }

    private static List<byte[]> SimulateAndRender(uint seed) {
        RGB[] C = new[] {
            Hex("#111738"), Hex("#1d2f6e"), Hex("#2858ad"), Hex("#368ce0"),
            Hex("#5ecaf6"), Hex("#a8eeff"), Hex("#e2fcff"), Hex("#ffffff")
        };

        var R = new Rng(seed);

        // 6 organic branching glacial floor fractures on the 1:1 circular plane.
        var cracks = new List<CrackSeg>();
        for (int i = 0; i < 6; i++) {
            float baseAng = (float)i / 6f * TAU + 0.25f + R.Range(-0.16f, 0.16f);
            float rStart = R.Range(10f, 17f);
            float rEnd = REACH * R.Range(0.78f, 0.96f);
            float a = baseAng;
            float px = (float)Math.Cos(a) * rStart;
            float py = (float)Math.Sin(a) * rStart;
            float prevR = rStart;
            for (int s = 1; s <= 5; s++) {
                float nr = rStart + (rEnd - rStart) * (s / 5f);
                a += R.Range(-0.20f, 0.20f);
                float nx = (float)Math.Cos(a) * nr;
                float ny = (float)Math.Sin(a) * nr;
                cracks.Add(new CrackSeg { X0 = px, Y0 = py, X1 = nx, Y1 = ny, R0 = prevR, R1 = nr, Thick = s <= 2 ? 1.5f : 1.0f });
                if (s == 2 || s == 3) {
                    float side = (s == 2 ? 1f : -1f) * (i % 2 == 0 ? 1f : -1f);
                    float ba = a + side * R.Range(0.48f, 0.78f);
                    float blen = R.Range(14f, 24f);
                    float bx = nx + (float)Math.Cos(ba) * blen;
                    float by = ny + (float)Math.Sin(ba) * blen;
                    float br = (float)Math.Sqrt(bx * bx + by * by);
                    cracks.Add(new CrackSeg { X0 = nx, Y0 = ny, X1 = bx, Y1 = by, R0 = nr, R1 = Math.Max(nr + 4f, br), Thick = 1.0f });
                }
                px = nx; py = ny; prevR = nr;
            }
        }

        // Radial frost tufts pointing outward around the 1:1 circular crust.
        var tufts = new List<RimTuft>();
        for (int i = 0; i < 72; i++) {
            float a = (float)i / 72f * TAU + R.Range(-0.03f, 0.03f);
            float rad = REACH * R.Range(0.88f, 1.00f);
            tufts.Add(new RimTuft { Ang = a, R = rad, Len = R.Range(2.2f, 5.5f), Bright = R.Chance(0.45f) });
        }

        // Two concentric 360-degree rings of radially pointing faceted ice crystal clusters.
        var sites = new List<CrystalSite>();

        // Inner glacial star ring (8 radial clusters framing the center cleanly).
        for (int i = 0; i < 8; i++) {
            float ang = (float)i / 8f * TAU + 0.20f + R.Range(-0.08f, 0.08f);
            float d = R.Range(0.32f, 0.42f) * REACH;
            float len = R.Range(19f, 26f);
            float hw = R.Range(4.8f, 6.2f);
            var site = new CrystalSite {
                Ang = ang, D = d, X = (float)Math.Cos(ang) * d, Y = (float)Math.Sin(ang) * d,
                Len = len, T0 = ReachedAt(d) + R.Range(0f, 0.025f), Phase = R.Next()
            };
            foreach (float s in new[] { -1f, 1f }) {
                site.Parts.Add(new RadialPart {
                    OffR = -1.5f, OffT = s * hw * 0.58f, AngOff = s * R.Range(0.38f, 0.56f),
                    Len = len * R.Range(0.50f, 0.68f), HalfW = hw * 0.65f
                });
            }
            site.Parts.Add(new RadialPart { OffR = 0f, OffT = 0f, AngOff = R.Range(-0.06f, 0.06f), Len = len, HalfW = hw });
            sites.Add(site);
        }

        // Outer circular glacial crown (16 alternating major & minor outward radial crystal clusters).
        for (int i = 0; i < 16; i++) {
            float ang = (float)i / 16f * TAU + R.Range(-0.045f, 0.045f);
            bool majorPeak = (i % 2 == 0);
            float d = (majorPeak ? R.Range(0.73f, 0.81f) : R.Range(0.76f, 0.84f)) * REACH;
            float len = majorPeak ? R.Range(23f, 30f) : R.Range(14f, 20f);
            float hw = majorPeak ? R.Range(5.4f, 6.8f) : R.Range(3.8f, 5.0f);
            var site = new CrystalSite {
                Ang = ang, D = d, X = (float)Math.Cos(ang) * d, Y = (float)Math.Sin(ang) * d,
                Len = len, T0 = ReachedAt(d) + R.Range(0f, 0.028f), Phase = R.Next()
            };
            int sides = majorPeak ? 2 : 1;
            for (int k = 0; k < sides; k++) {
                float s = (sides == 2) ? (k == 0 ? -1f : 1f) : ((i % 4 == 1) ? 1f : -1f);
                site.Parts.Add(new RadialPart {
                    OffR = -1.5f, OffT = s * hw * 0.60f, AngOff = s * R.Range(0.36f, 0.56f),
                    Len = len * R.Range(0.52f, 0.70f), HalfW = hw * 0.66f
                });
            }
            site.Parts.Add(new RadialPart { OffR = 0f, OffT = 0f, AngOff = R.Range(-0.06f, 0.06f), Len = len, HalfW = hw });
            sites.Add(site);
        }

        var particles = new List<Particle>();
        var shards = new List<Shard>();
        var lights = new List<LightItem>();

        int totalFrames = (int)Math.Round(DURATION * FPS);
        float frameDt = 1f / FPS;
        int subSteps = 5;
        float dt = frameDt / subSteps;

        float t = 0f;
        bool released = false;
        var outFrames = new List<byte[]>(totalFrames);

        Action<int, float, float, float, float, float, RGB, float> spawnP = (kind, x, y, vx, vy, life, col, size) => {
            particles.Add(new Particle {
                Kind = kind, X = x, Y = y, Vx = vx, Vy = vy, Life = life, Max = life, Col = col, Size = size, Seed = R.Range(0f, 100f)
            });
        };

        for (int fi = 0; fi < totalFrames; fi++) {
            float targetT = (fi == totalFrames - 1) ? DURATION : fi * frameDt;
            while (t < targetT - 1e-6f) {
                float step = Math.Min(dt, targetT - t);
                t += step;

                // Phase 1: Gathering streaks & mist in true 1:1 circular top-down swirl.
                if (t < CHARGE - 0.03f) {
                    if (R.Chance(0.95f)) {
                        float a = R.Range(0f, TAU);
                        float D = R.Range(32f, 72f);
                        float T = R.Range(0.14f, 0.21f);
                        float x = (float)Math.Cos(a) * D;
                        float y = (float)Math.Sin(a) * D;
                        float v = (D * 3f) / ((float)Math.Exp(3f * T) - 1f);
                        spawnP(0, x, y, -(float)Math.Cos(a) * v, -(float)Math.Sin(a) * v, T, R.Chance(0.5f) ? C[6] : C[5], 1f);
                    }
                    if (R.Chance(0.32f)) {
                        float a = R.Range(0f, TAU);
                        float D = R.Range(34f, 64f);
                        float sp = R.Range(48f, 82f);
                        spawnP(1, (float)Math.Cos(a) * D, (float)Math.Sin(a) * D, -(float)Math.Cos(a) * sp, -(float)Math.Sin(a) * sp, R.Range(0.20f, 0.32f), C[6], R.Range(2.8f, 4.4f));
                    }
                }

                // Release burst.
                if (t >= CHARGE && !released) {
                    released = true;
                    lights.Add(new LightItem { X = 0f, Y = 0f, R = 92f, Col = C[4], K = 0.80f, Life = 0.46f, Max = 0.46f });
                    lights.Add(new LightItem { X = 0f, Y = 0f, R = 50f, Col = WHITE, K = 0.76f, Life = 0.13f, Max = 0.13f });
                    for (int i = 0; i < 28; i++) {
                        float a = (float)i / 28f * TAU + R.Range(-0.12f, 0.12f);
                        float sp = R.Range(75f, 175f);
                        shards.Add(new Shard {
                            X = R.Range(-3f, 3f), Y = R.Range(-3f, 3f),
                            Vx = (float)Math.Cos(a) * sp, Vy = (float)Math.Sin(a) * sp,
                            A = a, Va = R.Range(-14f, 14f), S = R.Range(2.0f, 3.8f),
                            Col = R.Pick(new[] { C[7], C[6], C[5] }), Life = R.Range(0.55f, 0.92f), Max = 0.9f
                        });
                    }
                    for (int i = 0; i < 18; i++) {
                        float a = R.Range(0f, TAU);
                        float sp = R.Range(40f, 130f);
                        spawnP(2, 0f, 0f, (float)Math.Cos(a) * sp, (float)Math.Sin(a) * sp, R.Range(0.80f, 1.25f), R.Chance(0.55f) ? WHITE : C[6], R.Range(0.7f, 1.6f));
                    }
                }

                // Expanding circular wave frost mist & snowflakes around 360 degrees.
                float fr = FrontRadius(t);
                if (t > CHARGE && t < CHARGE + SPREAD) {
                    for (int k = 0; k < 4; k++) {
                        float a = R.Range(0f, TAU);
                        float rx = (float)Math.Cos(a) * fr;
                        float ry = (float)Math.Sin(a) * fr;
                        float sp = R.Range(14f, 44f);
                        spawnP(1, rx + R.Range(-2f, 2f), ry + R.Range(-2f, 2f), (float)Math.Cos(a) * sp, (float)Math.Sin(a) * sp, R.Range(0.42f, 0.72f), R.Chance(0.65f) ? C[6] : C[5], R.Range(3.2f, 5.4f) * (1f - 0.25f * (fr / REACH)));
                        if (R.Chance(0.35f)) {
                            float fsp = R.Range(14f, 40f);
                            spawnP(2, rx, ry, (float)Math.Cos(a) * fsp, (float)Math.Sin(a) * fsp, R.Range(0.72f, 1.15f), R.Chance(0.5f) ? WHITE : C[6], R.Range(0.65f, 1.4f));
                        }
                    }
                }

                // Crystal radial punch-ups.
                foreach (var s in sites) {
                    if (!s.Up && t >= s.T0) {
                        s.Up = true;
                        int sc = 2;
                        for (int i = 0; i < sc; i++) {
                            float a = s.Ang + R.Range(-0.55f, 0.55f);
                            float sp = R.Range(40f, 100f);
                            shards.Add(new Shard {
                                X = s.X, Y = s.Y,
                                Vx = (float)Math.Cos(a) * sp, Vy = (float)Math.Sin(a) * sp,
                                A = a, Va = R.Range(-14f, 14f), S = R.Range(1.6f, 3.2f),
                                Col = R.Pick(new[] { C[7], C[6], C[5] }), Life = R.Range(0.45f, 0.78f), Max = 0.78f
                            });
                        }
                        spawnP(1, s.X, s.Y, (float)Math.Cos(s.Ang) * R.Range(10f, 24f), (float)Math.Sin(s.Ang) * R.Range(10f, 24f), R.Range(0.38f, 0.68f), C[6], R.Range(3.2f, 5.0f));
                        float tipX = s.X + (float)Math.Cos(s.Ang) * s.Len * 0.72f;
                        float tipY = s.Y + (float)Math.Sin(s.Ang) * s.Len * 0.72f;
                        spawnP(3, tipX, tipY, 0f, 0f, R.Range(0.28f, 0.48f), C[6], R.Range(1.1f, 2.3f));
                    }
                }

                // Hold phase: sparkling glints across crystal tips + gentle orbiting frost mist & snow.
                if (t > CHARGE + 0.18f && t < HOLD + 0.10f) {
                    if (R.Chance(0.65f)) {
                        var s = R.Pick(sites);
                        if (s.Up) {
                            float q = R.Range(0.35f, 0.95f);
                            spawnP(3, s.X + (float)Math.Cos(s.Ang) * s.Len * q, s.Y + (float)Math.Sin(s.Ang) * s.Len * q, 0f, 0f, R.Range(0.24f, 0.44f), R.Chance(0.55f) ? C[6] : WHITE, R.Range(0.8f, 2.2f));
                        }
                    }
                    if (t < HOLD - 0.18f && R.Chance(0.28f)) {
                        float a = R.Range(0f, TAU);
                        float rad = R.Range(0.65f, 0.96f) * fr;
                        spawnP(1, (float)Math.Cos(a) * rad, (float)Math.Sin(a) * rad, (float)Math.Cos(a) * R.Range(4f, 12f), (float)Math.Sin(a) * R.Range(4f, 12f), R.Range(0.42f, 0.68f), C[5], R.Range(3.2f, 5.0f));
                    }
                    if (t < HOLD - 0.22f && R.Chance(0.32f)) {
                        float a = R.Range(0f, TAU);
                        float rad = (float)Math.Sqrt(R.Next()) * fr * 0.94f;
                        float swirl = a + 1.4f;
                        spawnP(2, (float)Math.Cos(a) * rad, (float)Math.Sin(a) * rad, (float)Math.Cos(swirl) * R.Range(6f, 16f), (float)Math.Sin(swirl) * R.Range(6f, 16f), R.Range(0.58f, 0.88f), R.Chance(0.5f) ? WHITE : C[6], R.Range(0.6f, 1.45f));
                    }
                }

                // Melt phase: cold mist evaporating outward cleanly before DURATION.
                if (t > HOLD && t < HOLD + MELT - 0.16f) {
                    if (R.Chance(0.36f)) {
                        float a = R.Range(0f, TAU);
                        float rad = R.Range(0.30f, 0.94f) * REACH;
                        spawnP(1, (float)Math.Cos(a) * rad, (float)Math.Sin(a) * rad, (float)Math.Cos(a) * R.Range(8f, 20f), (float)Math.Sin(a) * R.Range(8f, 20f), R.Range(0.26f, 0.42f), C[5], R.Range(3.0f, 4.8f));
                    }
                }

                // Update particles (radial drag, zero fake vertical gravity).
                for (int i = particles.Count - 1; i >= 0; i--) {
                    var q = particles[i];
                    if ((q.Life -= step) <= 0f) { particles.RemoveAt(i); continue; }
                    if (q.Kind == 0) {
                        q.Vx += q.Vx * 3f * step;
                        q.Vy += q.Vy * 3f * step;
                    } else if (q.Kind == 1) {
                        q.Vx -= q.Vx * 2.4f * step;
                        q.Vy -= q.Vy * 2.4f * step;
                    } else if (q.Kind == 2) {
                        q.Vx -= q.Vx * 1.8f * step;
                        q.Vy -= q.Vy * 1.8f * step;
                    }
                    q.X += q.Vx * step;
                    q.Y += q.Vy * step;
                }

                // Update top-down sliding ice shards (decelerate cleanly across the circular floor).
                for (int i = shards.Count - 1; i >= 0; i--) {
                    var b = shards[i];
                    if ((b.Life -= step) <= 0f) { shards.RemoveAt(i); continue; }
                    b.Vx -= b.Vx * 3.0f * step;
                    b.Vy -= b.Vy * 3.0f * step;
                    b.Va -= b.Va * 2.2f * step;
                    b.X += b.Vx * step;
                    b.Y += b.Vy * step;
                    b.A += b.Va * step;
                }

                // Update lights.
                for (int i = lights.Count - 1; i >= 0; i--) {
                    if ((lights[i].Life -= step) <= 0f) lights.RemoveAt(i);
                }
            }

            // Render frame.
            var fb = new FrameBuf(W, H, OX, OY);
            if (fi < totalFrames - 1) {
                float fr = FrontRadius(t);
                float sinkVal = Smooth(HOLD, HOLD + MELT, t);
                float floorOut = 1f - Smooth(HOLD - 0.04f, HOLD + MELT + 0.08f, t);
                float glazeOut = 1f - Smooth(HOLD - 0.08f, HOLD + MELT * 0.88f, t);
                float crackOut = 1f - Smooth(HOLD - 0.12f, HOLD + MELT * 0.72f, t);

                // 1. Frozen ground glaze + crisp 1:1 circular frost rim + glacial fractures.
                if (floorOut > 0.005f && t > CHARGE && fr >= 4f) {
                    if (glazeOut > 0.005f) {
                        fb.Disc(0f, 0f, fr * 0.98f, C[2], 0.18f * glazeOut);
                        fb.Disc(0f, 0f, fr * 0.54f, C[4], 0.13f * glazeOut);
                        for (int i = 0; i < 16; i++) {
                            float ang = (float)i / 16f * TAU;
                            fb.Disc((float)Math.Cos(ang) * fr * 0.80f, (float)Math.Sin(ang) * fr * 0.80f, Math.Max(7f, fr * 0.21f), C[4], 0.16f * glazeOut);
                        }
                    }

                    // Crisp circular outer frost crust rim that dissolves in frosty patches during melt.
                    DrawBand(fb, 0f, 0f, fr, 4.4f, 0.78f * floorOut, C, t - CHARGE < 0.08f, true);

                    // Branching glacial floor cracks.
                    if (crackOut > 0.01f) {
                        foreach (var seg in cracks) DrawCrackSeg(fb, seg, fr, C, 0.72f * crackOut);
                    }

                    // Outward-pointing crystalline frost tufts along the circular crust.
                    foreach (var tf in tufts) {
                        if (fr < tf.R) continue;
                        float a = floorOut * Clamp01((fr - tf.R) / 7f);
                        float ca = (float)Math.Cos(tf.Ang), sa = (float)Math.Sin(tf.Ang);
                        float bx = ca * tf.R, by = sa * tf.R;
                        int th = (int)Math.Round(tf.Len * a);
                        for (int j = 0; j <= th; j++) {
                            float px = bx + ca * j, py = by + sa * j;
                            RGB col = (j == th || (j == 0 && tf.Bright)) ? WHITE : C[5];
                            if (a > 0.45f) fb.Dot(px, py, col, a * 0.88f);
                            else fb.Blend(px, py, C[6], a * 0.65f);
                        }
                    }
                }

                // 2. Expanding 1:1 circular shockwave ring + leading pulse.
                if (t >= CHARGE) {
                    float u = Clamp01((t - CHARGE) / (SPREAD + 0.15f));
                    if (u < 1f) {
                        float alpha = u < 0.70f ? 1f : (1f - u) / 0.30f;
                        float thick = Math.Max(2.5f, 11.5f * (float)Math.Pow(1f - u, 0.72));
                        DrawBand(fb, 0f, 0f, fr + 2f, thick, alpha, C, t - CHARGE < 0.12f, false);
                        if (u < 0.55f) {
                            float lead = fr + 2f + 5f * (1f - u / 0.55f);
                            DrawBand(fb, 0f, 0f, lead, 1.8f, (1f - u / 0.55f) * 0.92f, C, true, false);
                        }
                        for (int i = 0; i < 14; i++) {
                            float ang = (float)i / 14f * TAU;
                            fb.Glow((float)Math.Cos(ang) * (fr + 2f), (float)Math.Sin(ang) * (fr + 2f), 20f, C[5], 0.30f * (1f - u));
                        }
                    }
                }

                // 3. Radial outward-pointing 3D-faceted ice crystal rings.
                if (sinkVal < 1f) {
                    foreach (var s in sites) {
                        if (!s.Up) continue;
                        float g = OutBack(Clamp01((t - s.T0) / 0.095f), 2.2f);
                        bool white = t < s.T0 + 0.035f;
                        float sw = (((t - s.T0) * 0.78f + s.Phase * 3f) % 1.45f) / 0.42f;
                        float ca = (float)Math.Cos(s.Ang), sa = (float)Math.Sin(s.Ang);
                        float tx = -sa, ty = ca;
                        float shA = (1f - sinkVal) * Clamp01(g) * 0.45f;
                        if (shA > 0.05f) {
                            fb.Disc(s.X + ca * 4f, s.Y + sa * 4f, 6.5f * (1f - sinkVal * 0.3f), C[0], shA);
                        }
                        foreach (var q in s.Parts) {
                            float bx = s.X + ca * q.OffR + tx * q.OffT;
                            float by = s.Y + sa * q.OffR + ty * q.OffT;
                            DrawRadialCrystal(
                                fb,
                                bx,
                                by,
                                s.Ang + q.AngOff,
                                q.Len * g * (1f - sinkVal),
                                q.HalfW * (1f - sinkVal * 0.25f),
                                C,
                                1f,
                                white,
                                sw <= 1f ? sw : -1f
                            );
                        }
                    }
                }

                // 4. Center snowflake anticipation -> release 8-ray flare.
                if (t < CHARGE) {
                    float k = t / CHARGE;
                    float b1 = (t - CHARGE * 0.55f);
                    float b2 = (t - CHARGE * 0.85f);
                    float beat = 1f + 0.24f * (float)Math.Exp(-(b1 * b1) / 0.0014) + 0.28f * (float)Math.Exp(-(b2 * b2) / 0.0014);
                    DrawSnowflake(fb, C, 0f, 0f, (2.6f + 7.2f * k * k) * beat, t * 5.2f, k);
                } else if (t < CHARGE + 0.20f) {
                    float a = (t - CHARGE) / 0.20f;
                    DrawFlare(fb, 0f, 0f, 44f * (float)Math.Pow(1f - a, 1.5), 1f - a, C);
                    fb.Glow(0f, 0f, 52f, WHITE, 0.58f * (1f - a));
                }

                // 5. Cold floor glow around the 1:1 circular crown.
                if (t > CHARGE) {
                    float k = (1f - Smooth(HOLD, HOLD + MELT + 0.20f, t)) * (0.88f + 0.12f * (float)Math.Sin(t * 2.6f));
                    if (k > 0.01f && fr > 4f) {
                        fb.Glow(0f, 0f, 32f, C[4], 0.14f * k);
                        for (int i = 0; i < 12; i++) {
                            float ang = (float)i / 12f * TAU;
                            fb.Glow((float)Math.Cos(ang) * fr * 0.82f, (float)Math.Sin(ang) * fr * 0.82f, 26f, C[4], 0.15f * k);
                        }
                    }
                }

                // 6. Sliding shards, particles, and dynamic lights.
                foreach (var b in shards) {
                    float a = Math.Min(1f, b.Life / 0.32f);
                    float ca = (float)Math.Cos(b.A), sa = (float)Math.Sin(b.A);
                    for (float d = -b.S * 0.5f; d <= b.S * 0.5f; d += 0.5f) {
                        fb.Dot(b.X + ca * d, b.Y + sa * d, d > b.S * 0.5f - 0.6f ? WHITE : b.Col, a);
                    }
                }

                int[,] cross = { {1,0}, {-1,0}, {0,1}, {0,-1} };
                foreach (var q in particles) {
                    float k = Clamp01(q.Life / Math.Max(0.001f, q.Max));
                    if (q.Kind == 0) {
                        float sp = Math.Max(1f, (float)Math.Sqrt(q.Vx * q.Vx + q.Vy * q.Vy));
                        float ux = q.Vx / sp, uy = q.Vy / sp;
                        float L = Math.Max(1f, Math.Min(7f, sp / 30f));
                        for (float d = L; d >= 0f; d -= 0.5f) {
                            RGB col = d < 1f ? WHITE : (d < L * 0.5f ? q.Col : Scale(q.Col, 0.6f));
                            fb.Dot(q.X - ux * d, q.Y - uy * d, col, d < L * 0.5f ? 1f : 1.2f - d / L);
                        }
                        fb.Glow(q.X, q.Y, 4f, q.Col, 0.35f);
                    } else if (q.Kind == 1) {
                        float r = q.Size * (0.65f + (1f - k) * 0.9f);
                        fb.Disc(q.X, q.Y, r, q.Col, (float)Math.Pow(k, 1.25) * 0.42f);
                        fb.Glow(q.X, q.Y, r * 1.7f, C[5], 0.14f * k);
                    } else if (q.Kind == 2) {
                        float a = Math.Min(1f, k * 3f);
                        fb.Dot(q.X, q.Y, q.Col, a);
                        if (q.Size > 1.25f) {
                            for (int j = 0; j < 4; j++) fb.Dot(q.X + cross[j,0], q.Y + cross[j,1], Scale(q.Col, 0.8f), a * 0.8f);
                        }
                    } else {
                        float tw = 0.6f + 0.4f * (float)Math.Sin(t * (8f + (q.Seed % 5f)) + q.Seed);
                        if (q.Size < 1f) {
                            if (tw * k > 0.25f) fb.Px(q.X, q.Y, tw > 0.8f ? WHITE : q.Col);
                            fb.Glow(q.X, q.Y, 3f, q.Col, 0.40f * k * tw);
                        } else {
                            DrawSparkle(fb, q.X, q.Y, q.Size * tw * Math.Min(1f, k * 3f), q.Col, Scale(q.Col, 0.75f), 0.50f * k * tw);
                        }
                    }
                }

                foreach (var l in lights) {
                    float k = Clamp01(l.Life / l.Max);
                    fb.Glow(l.X, l.Y, l.R * (0.55f + 0.45f * k), l.Col, l.K * k * k);
                }
            }

            outFrames.Add(fb.CompositeRGBA());
        }
        return outFrames;
    }

    private static Bitmap MakeBitmapFromRGBA(int w, int h, byte[] rgba) {
        var bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        var data = bmp.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
        byte[] bgra = new byte[w * h * 4];
        for (int i = 0; i < w * h; i++) {
            int o = i * 4;
            bgra[o]     = rgba[o + 2];
            bgra[o + 1] = rgba[o + 1];
            bgra[o + 2] = rgba[o];
            bgra[o + 3] = rgba[o + 3];
        }
        Marshal.Copy(bgra, 0, data.Scan0, bgra.Length);
        bmp.UnlockBits(data);
        return bmp;
    }

    public static void Generate(string outDir) {
        Directory.CreateDirectory(outDir);
        var frames = SimulateAndRender(4u);
        var frames2 = SimulateAndRender(4u);

        if (frames.Count != frames2.Count) throw new Exception("Frame count mismatch");
        for (int i = 0; i < frames.Count; i++) {
            for (int j = 0; j < frames[i].Length; j++) {
                if (frames[i][j] != frames2[i][j]) throw new Exception("Non-deterministic pixel at frame " + i);
            }
        }

        int edgePixels = 0;
        foreach (var buf in frames) {
            for (int x = 0; x < W; x++) {
                if (buf[x * 4 + 3] > 12) edgePixels++;
                if (buf[((H - 1) * W + x) * 4 + 3] > 12) edgePixels++;
            }
            for (int y = 0; y < H; y++) {
                if (buf[(y * W) * 4 + 3] > 12) edgePixels++;
                if (buf[(y * W + (W - 1)) * 4 + 3] > 12) edgePixels++;
            }
        }
        int lastNonZero = 0;
        var last = frames[frames.Count - 1];
        for (int i = 3; i < last.Length; i += 4) if (last[i] > 0) lastNonZero++;

        int n = frames.Count;
        int cols = 9;
        int rows = (int)Math.Ceiling((double)n / cols);
        int sheetW = cols * W;
        int sheetH = rows * H;
        byte[] sheetRGBA = new byte[sheetW * sheetH * 4];
        for (int fi = 0; fi < n; fi++) {
            int cx = (fi % cols) * W;
            int cy = (fi / cols) * H;
            byte[] src = frames[fi];
            for (int y = 0; y < H; y++) {
                Buffer.BlockCopy(src, y * W * 4, sheetRGBA, ((cy + y) * sheetW + cx) * 4, W * 4);
            }
        }
        using (var bmp = MakeBitmapFromRGBA(sheetW, sheetH, sheetRGBA)) {
            bmp.Save(Path.Combine(outDir, "frost-nova.png"), ImageFormat.Png);
        }

        int sampleCount = 16;
        int cCols = 4, cRows = 4;
        int pad = 4;
        int cw = cCols * (W + pad) + pad;
        int ch = cRows * (H + pad) + pad;
        byte[] contactRGBA = new byte[cw * ch * 4];
        for (int i = 0; i < cw * ch; i++) {
            int o = i * 4;
            contactRGBA[o] = 24; contactRGBA[o + 1] = 26; contactRGBA[o + 2] = 36; contactRGBA[o + 3] = 255;
        }
        for (int si = 0; si < sampleCount; si++) {
            int fi = (int)Math.Round((double)si / (sampleCount - 1) * (n - 1));
            int ox = pad + (si % cCols) * (W + pad);
            int oy = pad + (si / cCols) * (H + pad);
            byte[] src = frames[fi];
            for (int y = 0; y < H; y++) {
                for (int x = 0; x < W; x++) {
                    int so = (y * W + x) * 4;
                    float a = src[so + 3] / 255f;
                    int dst = ((oy + y) * cw + (ox + x)) * 4;
                    int bgR = ((x / 24 + y / 24) % 2 == 0) ? 30 : 35;
                    int bgG = ((x / 24 + y / 24) % 2 == 0) ? 32 : 38;
                    int bgB = ((x / 24 + y / 24) % 2 == 0) ? 44 : 50;
                    contactRGBA[dst]     = (byte)Math.Round(src[so]     * a + bgR * (1f - a));
                    contactRGBA[dst + 1] = (byte)Math.Round(src[so + 1] * a + bgG * (1f - a));
                    contactRGBA[dst + 2] = (byte)Math.Round(src[so + 2] * a + bgB * (1f - a));
                    contactRGBA[dst + 3] = 255;
                }
            }
        }
        using (var cbmp = MakeBitmapFromRGBA(cw, ch, contactRGBA)) {
            cbmp.Save(Path.Combine(outDir, "contact.png"), ImageFormat.Png);
        }

        int durMs = (int)Math.Round(1000.0 / FPS);
        var sb = new StringBuilder();
        sb.AppendLine("{");
        sb.AppendLine(" \"frames\": [");
        for (int fi = 0; fi < n; fi++) {
            int fx = (fi % cols) * W;
            int fy = (fi / cols) * H;
            sb.AppendLine("  {");
            sb.AppendFormat("   \"filename\": \"frost-nova {0}\",\n", fi);
            sb.AppendFormat("   \"frame\": {{ \"x\": {0}, \"y\": {1}, \"w\": {2}, \"h\": {3} }},\n", fx, fy, W, H);
            sb.AppendLine("   \"rotated\": false,");
            sb.AppendLine("   \"trimmed\": false,");
            sb.AppendFormat("   \"spriteSourceSize\": {{ \"x\": 0, \"y\": 0, \"w\": {0}, \"h\": {1} }},\n", W, H);
            sb.AppendFormat("   \"sourceSize\": {{ \"w\": {0}, \"h\": {1} }},\n", W, H);
            sb.AppendFormat("   \"duration\": {0}\n", durMs);
            sb.AppendLine(fi < n - 1 ? "  }," : "  }");
        }
        sb.AppendLine(" ],");
        sb.AppendLine(" \"meta\": {");
        sb.AppendLine("  \"app\": \"pixelfx\",");
        sb.AppendLine("  \"image\": \"frost-nova.png\",");
        sb.AppendLine("  \"format\": \"RGBA8888\",");
        sb.AppendFormat("  \"size\": {{ \"w\": {0}, \"h\": {1} }},\n", sheetW, sheetH);
        sb.AppendLine("  \"scale\": \"1\",");
        sb.AppendLine("  \"pixelfx\": {");
        sb.AppendLine("   \"id\": \"ice/frost-nova\",");
        sb.AppendLine("   \"name\": \"Frost nova (ground-tilted circular)\",");
        sb.AppendFormat(CultureInfo.InvariantCulture, "   \"fps\": {0},\n", FPS);
        sb.AppendFormat(CultureInfo.InvariantCulture, "   \"duration\": {0:0.00},\n", DURATION);
        sb.AppendLine("   \"loop\": false,");
        sb.AppendFormat("   \"frames\": {0},\n", n);
        sb.AppendFormat("   \"cols\": {0},\n", cols);
        sb.AppendFormat("   \"rows\": {0},\n", rows);
        sb.AppendFormat("   \"frameSize\": [{0}, {1}],\n", W, H);
        sb.AppendFormat("   \"pivot\": [{0}, {1}]\n", OX, OY);
        sb.AppendLine("  }");
        sb.AppendLine(" }");
        sb.AppendLine("}");
        File.WriteAllText(Path.Combine(outDir, "frost-nova.json"), sb.ToString(), new UTF8Encoding(false));

        Console.WriteLine(string.Format(CultureInfo.InvariantCulture,
            "PASS ice/frost-nova: {0} frames @ {1}fps, {2}x{3} (sheet {4}x{5}), pivot=[{6},{7}], sy={8}, lastNonZero={9}, edgePixels={10}",
            n, FPS, W, H, sheetW, sheetH, OX, OY, SY, lastNonZero, edgePixels));
    }
}
'@

Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing
[IceFrostNovaGen]::Generate($outDir)
