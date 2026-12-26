param(
    [string]$ProjectRoot = "d:\ProjectVNG",
    [string]$PreviewDir = "C:\Users\Ikari\.gemini\antigravity\brain\81b5e85e-566a-4ade-83bd-cd7a7fe52b2d\scratch\previews"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$csCode = @"
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

public static class GothicLightArtistV2
{
    private static readonly Color Ink       = Color.FromArgb(255, 18, 16, 25);
    private static readonly Color StoneDeep = Color.FromArgb(255, 32, 31, 40);
    private static readonly Color StoneDark = Color.FromArgb(255, 46, 45, 56);
    private static readonly Color StoneMid  = Color.FromArgb(255, 68, 67, 80);
    private static readonly Color StoneHi   = Color.FromArgb(255, 94, 93, 108);
    private static readonly Color StoneSpec = Color.FromArgb(255, 118, 117, 132);

    private static readonly Color IronDeep  = Color.FromArgb(255, 24, 24, 33);
    private static readonly Color IronDark  = Color.FromArgb(255, 36, 37, 48);
    private static readonly Color IronMid   = Color.FromArgb(255, 56, 58, 72);
    private static readonly Color IronHi    = Color.FromArgb(255, 86, 90, 106);

    private static readonly Color BronzeDp  = Color.FromArgb(255, 50, 35, 20);
    private static readonly Color BronzeDk  = Color.FromArgb(255, 76, 55, 31);
    private static readonly Color BronzeMd  = Color.FromArgb(255, 118, 86, 48);
    private static readonly Color BronzeHi  = Color.FromArgb(255, 164, 125, 72);
    private static readonly Color BronzeSp  = Color.FromArgb(255, 204, 168, 112);

    private static readonly Color WaxDk     = Color.FromArgb(255, 112, 102, 90);
    private static readonly Color WaxMd     = Color.FromArgb(255, 162, 148, 128);
    private static readonly Color WaxHi     = Color.FromArgb(255, 208, 194, 168);

    private static readonly Color AmbDeep   = Color.FromArgb(255, 122, 38, 14);
    private static readonly Color AmbOut    = Color.FromArgb(255, 180, 68, 22);
    private static readonly Color AmbMid    = Color.FromArgb(255, 232, 130, 38);
    private static readonly Color AmbHi     = Color.FromArgb(255, 252, 200, 92);
    private static readonly Color AmbCore   = Color.FromArgb(255, 255, 244, 198);

    private static readonly Color CynDeep   = Color.FromArgb(255, 18, 56, 72);
    private static readonly Color CynOut    = Color.FromArgb(255, 32, 98, 120);
    private static readonly Color CynMid    = Color.FromArgb(255, 68, 164, 186);
    private static readonly Color CynHi     = Color.FromArgb(255, 138, 224, 236);
    private static readonly Color CynCore   = Color.FromArgb(255, 220, 252, 255);

    private static readonly Color AmethDp   = Color.FromArgb(255, 32, 24, 48);
    private static readonly Color AmethDk   = Color.FromArgb(255, 50, 38, 72);
    private static readonly Color AmethMd   = Color.FromArgb(255, 82, 62, 114);
    private static readonly Color AmethHi   = Color.FromArgb(255, 124, 98, 164);

    private static readonly Color CrimDeep  = Color.FromArgb(255, 68, 14, 34);
    private static readonly Color CrimOut   = Color.FromArgb(255, 112, 26, 56);
    private static readonly Color CrimMid   = Color.FromArgb(255, 174, 46, 86);
    private static readonly Color CrimHi    = Color.FromArgb(255, 228, 96, 134);
    private static readonly Color CrimCore  = Color.FromArgb(255, 254, 206, 178);

    private static uint Hash(int x, int y, int seed)
    {
        uint h = (uint)(x * 374761393 + y * 668265263 + seed * 1442695041);
        h = (h ^ (h >> 13)) * 1274126177u;
        return h ^ (h >> 16);
    }

    private class PixelCanvas
    {
        public int W, H;
        public Color[,] Px;
        public PixelCanvas(int w, int h) { W = w; H = h; Px = new Color[w, h]; }
        public void Set(int x, int y, Color c)
        {
            if (x >= 0 && x < W && y >= 0 && y < H) Px[x, y] = c;
        }
        public void ClearPx(int x, int y)
        {
            if (x >= 0 && x < W && y >= 0 && y < H) Px[x, y] = Color.Empty;
        }
        public void Rect(int x0, int y0, int w, int h, Color c)
        {
            for (int y = y0; y < y0 + h; y++)
                for (int x = x0; x < x0 + w; x++) Set(x, y, c);
        }
        public void BorderRect(int x0, int y0, int w, int h, Color fill, Color topCol, Color sideCol)
        {
            for (int y = y0; y < y0 + h; y++)
            {
                for (int x = x0; x < x0 + w; x++)
                {
                    if (y == y0 || y == y0 + h - 1 || x == x0 || x == x0 + w - 1) Set(x, y, Ink);
                    else if (y == y0 + 1) Set(x, y, topCol);
                    else if (x >= x0 + w - 3) Set(x, y, sideCol);
                    else Set(x, y, fill);
                }
            }
        }
        // Crisp 2.5D beveled gothic stone plinth tier with top plane + front bevel + chipped stone joints
        public void GothicPlinth(int cx, int bottomY, int halfW, int frontH, int topH, int seed, Color? runeGlow = null)
        {
            int topY = bottomY - frontH - topH;
            int frontY = bottomY - frontH;
            // Top beveled surface (trapezoid)
            for (int y = topY; y < frontY; y++)
            {
                double t = (double)(y - topY) / Math.Max(1, topH);
                int hw = (int)Math.Round(halfW - (1.0 - t) * 4.5);
                for (int dx = -hw; dx <= hw; dx++)
                {
                    if (y == topY || Math.Abs(dx) == hw) Set(cx + dx, y, Ink);
                    else
                    {
                        uint n = Hash(cx + dx, y, seed) % 100;
                        Color c = (dx < -hw * 0.25) ? ((n < 22) ? StoneMid : StoneSpec)
                                : (dx > hw * 0.35 ? ((n < 25) ? StoneDark : StoneMid) : ((n < 15) ? StoneDark : StoneHi));
                        Set(cx + dx, y, c);
                    }
                }
            }
            // Front face with recessed bevel & carved stone joints
            for (int y = frontY; y <= bottomY; y++)
            {
                int hw = halfW - ((y == bottomY) ? 1 : 0);
                for (int dx = -hw; dx <= hw; dx++)
                {
                    if (y == bottomY || Math.Abs(dx) == hw) Set(cx + dx, y, Ink);
                    else if (y == frontY) Set(cx + dx, y, (dx < 0) ? StoneSpec : StoneHi);
                    else if (y == frontY + 1) Set(cx + dx, y, StoneDark);
                    else
                    {
                        uint n = Hash(cx + dx, y, seed + 7) % 100;
                        Color c = (dx < -hw * 0.35) ? ((n < 22) ? StoneMid : StoneHi)
                                : (dx > hw * 0.30 || y >= bottomY - 2 ? ((n < 25) ? StoneDeep : StoneDark) : ((n < 18) ? StoneDark : StoneMid));
                        Set(cx + dx, y, c);
                    }
                }
            }
            // Vertical masonry seam & tiny crack
            int jx1 = cx - halfW / 2;
            int jx2 = cx + halfW / 3;
            for (int y = frontY + 1; y < bottomY; y++)
            {
                Set(jx1, y, Ink);
                if (y < bottomY - 1) Set(jx1 + 1, y, StoneHi);
                if ((y - frontY) < frontH - 2) Set(jx2 + ((y - frontY) / 3), y, StoneDeep);
            }
            // Optional carved rune band
            if (runeGlow.HasValue && frontH >= 7)
            {
                int ry = frontY + frontH / 2 + 1;
                for (int dx = -halfW + 5; dx <= halfW - 5; dx += 4)
                {
                    if (Math.Abs(dx - (jx1 - cx)) <= 2) continue;
                    Set(cx + dx, ry, runeGlow.Value);
                    if (Hash(dx, ry, seed) % 3 != 0) Set(cx + dx, ry - 1, runeGlow.Value);
                }
            }
        }
        public void IronPillar(int cx, int y0, int y1, int halfW, bool bronze = false)
        {
            Color dp = bronze ? BronzeDp : IronDeep;
            Color dk = bronze ? BronzeDk : IronDark;
            Color md = bronze ? BronzeMd : IronMid;
            Color hi = bronze ? BronzeHi : IronHi;
            for (int y = y0; y <= y1; y++)
            {
                Set(cx - halfW - 1, y, Ink);
                Set(cx + halfW + 1, y, Ink);
                for (int dx = -halfW; dx <= halfW; dx++)
                {
                    double t = (halfW == 0) ? 0.0 : (double)dx / halfW;
                    Color c = (t < -0.3) ? hi : (t > 0.55 ? dp : (t > 0.15 ? dk : md));
                    Set(cx + dx, y, c);
                }
            }
        }
        public void BronzeBand(int cx, int y0, int halfW, int h)
        {
            for (int y = y0; y < y0 + h; y++)
            {
                for (int dx = -halfW; dx <= halfW; dx++)
                {
                    if (y == y0 || y == y0 + h - 1 || Math.Abs(dx) == halfW) Set(cx + dx, y, Ink);
                    else if (y == y0 + 1) Set(cx + dx, y, (dx < 0) ? BronzeSp : BronzeHi);
                    else Set(cx + dx, y, (dx < -halfW / 3) ? BronzeHi : (dx > halfW / 3 ? BronzeDk : BronzeMd));
                }
            }
        }
        public void GothicBowl(int cx, int rimY, int topHW, int depth, bool bronzeRim)
        {
            // Outer iron bowl silhouette with curved 3D shading + dark ink seam
            for (int dy = 0; dy <= depth; dy++)
            {
                double t = (double)dy / depth;
                int hw = (int)Math.Round(topHW * Math.Cos(t * Math.PI * 0.44));
                int y = rimY + dy;
                Set(cx - hw - 1, y, Ink);
                Set(cx + hw + 1, y, Ink);
                for (int dx = -hw; dx <= hw; dx++)
                {
                    double nx = (double)dx / Math.Max(1, hw);
                    Color c = (dy >= depth - 2) ? IronDeep
                            : (nx < -0.35 ? IronHi : (nx > 0.42 ? IronDeep : (nx > 0.12 ? IronDark : IronMid)));
                    // Vertical gothic ribs on bowl
                    if (dy > 3 && dy < depth - 2 && Math.Abs(dx) % 7 == 0) c = (nx < 0) ? IronDark : IronDeep;
                    Set(cx + dx, y, c);
                }
            }
            // Elliptical top rim + dark recessed coal interior
            for (int dy = -4; dy <= 4; dy++)
            {
                int hw = (int)Math.Round((topHW + 2) * Math.Sqrt(Math.Max(0.0, 1.0 - (dy * dy) / 20.0)));
                int y = rimY + dy;
                for (int dx = -hw; dx <= hw; dx++)
                {
                    double d = Math.Sqrt((dx * dx) / (double)((topHW + 2) * (topHW + 2)) + (dy * dy) / 18.0);
                    if (d > 0.92 && d <= 1.04) Set(cx + dx, y, Ink);
                    else if (d > 0.74 && d <= 0.92)
                    {
                        Color rim = bronzeRim ? ((dx < -4) ? BronzeSp : (dx > 8 ? BronzeDk : BronzeMd))
                                              : ((dx < -4) ? IronHi : (dx > 8 ? IronDeep : IronMid));
                        Set(cx + dx, y, rim);
                    }
                    else if (d <= 0.74) Set(cx + dx, y, Ink);
                }
            }
        }
        public void Disk(double cx, double cy, double rx, double ry, Color c)
        {
            int x0 = (int)Math.Floor(cx - rx - 1), x1 = (int)Math.Ceiling(cx + rx + 1);
            int y0 = (int)Math.Floor(cy - ry - 1), y1 = (int)Math.Ceiling(cy + ry + 1);
            for (int y = y0; y <= y1; y++)
                for (int x = x0; x <= x1; x++)
                {
                    double dx = (x - cx) / rx, dy = (y - cy) / ry;
                    if (dx * dx + dy * dy <= 1.0) Set(x, y, c);
                }
        }
        public void OutlinedRing(double cx, double cy, double rx, double ry, double thick, Color dp, Color dk, Color md, Color hi)
        {
            int x0 = (int)Math.Floor(cx - rx - thick - 2), x1 = (int)Math.Ceiling(cx + rx + thick + 2);
            int y0 = (int)Math.Floor(cy - ry - thick - 2), y1 = (int)Math.Ceiling(cy + ry + thick + 2);
            double maxR = Math.Max(rx, ry);
            double relT = thick / maxR;
            double inkT = (thick + 1.15) / maxR;
            for (int y = y0; y <= y1; y++)
                for (int x = x0; x <= x1; x++)
                {
                    double dx = (x - cx) / rx, dy = (y - cy) / ry;
                    double d = Math.Sqrt(dx * dx + dy * dy);
                    double ad = Math.Abs(d - 1.0);
                    if (ad <= relT)
                    {
                        Color c = (dx + dy < -0.45) ? hi : (dx + dy > 0.55 ? dp : (dx + dy > 0.15 ? dk : md));
                        Set(x, y, c);
                    }
                    else if (ad <= inkT)
                    {
                        Set(x, y, Ink);
                    }
                }
        }
        public void InkyLine(int x0, int y0, int x1, int y1, int rad, Color core, Color hi)
        {
            int steps = Math.Max(Math.Abs(x1 - x0), Math.Abs(y1 - y0));
            if (steps == 0) { Disk(x0, y0, rad + 1, rad + 1, Ink); Disk(x0, y0, rad, rad, core); return; }
            for (int i = 0; i <= steps; i++)
            {
                double t = (double)i / steps;
                int x = (int)Math.Round(x0 + (x1 - x0) * t);
                int y = (int)Math.Round(y0 + (y1 - y0) * t);
                Disk(x, y, rad + 1.05, rad + 1.05, Ink);
            }
            for (int i = 0; i <= steps; i++)
            {
                double t = (double)i / steps;
                int x = (int)Math.Round(x0 + (x1 - x0) * t);
                int y = (int)Math.Round(y0 + (y1 - y0) * t);
                Disk(x, y, rad, rad, core);
                Set(x - Math.Max(0, rad - 1), y, hi);
            }
        }
        public void DrawOrganicFlame(int cx, int baseY, int w, int h, Color cDp, Color cOut, Color cMid, Color cHi, Color cCore, int seed)
        {
            for (int dy = 0; dy <= h; dy++)
            {
                double v = (double)dy / h;
                double sway = Math.Sin(v * 6.2 + seed * 1.7) * (2.6 * v) + Math.Cos(v * 3.1 - seed) * (1.1 * v);
                double env = Math.Sin(Math.Pow(1.0 - v, 0.78) * Math.PI * 0.88 + 0.12) * Math.Pow(1.0 - v, 0.42);
                double width = w * env;
                int y = baseY - dy;
                int span = (int)Math.Ceiling(width) + 2;
                for (int dx = -span; dx <= span; dx++)
                {
                    double dist = Math.Abs(dx - sway) / Math.Max(0.75, width);
                    if (dist <= 1.0)
                    {
                        bool bayer = ((cx + dx + y) & 1) == 0;
                        Color col;
                        if (dist < 0.30 && v < 0.46) col = cCore;
                        else if (dist < 0.56 && v < 0.72) col = (dist > 0.46 && bayer) ? cMid : cHi;
                        else if (dist < 0.80) col = (dist > 0.72 && bayer) ? cOut : cMid;
                        else if (dist < 0.95) col = cOut;
                        else col = cDp;
                        Set(cx + dx, y, col);
                    }
                }
            }
            // Detached rising embers
            Set(cx - w / 2 - 1, baseY - h - 2, cHi);
            Set(cx + w / 3 + 2, baseY - h - 5, cMid);
            Set(cx, baseY - h - 8, cCore);
        }
        public void FacetedCrystal(int cx, int tipY, int baseY, int halfW, Color dp, Color dk, Color md, Color hi, Color? coreGlow = null)
        {
            int midY = tipY + (int)((baseY - tipY) * 0.56);
            for (int y = tipY; y <= baseY; y++)
            {
                double t = (y <= midY) ? (double)(y - tipY) / Math.Max(1, midY - tipY)
                                       : (double)(baseY - y) / Math.Max(1, baseY - midY);
                int hw = Math.Max(0, (int)Math.Round(t * halfW));
                Set(cx - hw - 1, y, Ink);
                Set(cx + hw + 1, y, Ink);
                int ridge = (int)Math.Round(-hw * 0.18);
                for (int dx = -hw; dx <= hw; dx++)
                {
                    Color col;
                    if (coreGlow.HasValue && Math.Abs(dx - ridge) <= Math.Max(1, hw / 3) && y > tipY + 5 && y < baseY - 4)
                        col = (Math.Abs(dx - ridge) <= 1) ? CynCore : coreGlow.Value;
                    else if (dx < ridge) col = (y <= midY) ? hi : md;
                    else if (dx > hw * 0.45) col = dp;
                    else col = (y <= midY) ? md : dk;
                    if (dx == ridge && !coreGlow.HasValue) col = hi;
                    Set(cx + dx, y, col);
                }
            }
            Set(cx, tipY - 1, Ink);
            Set(cx, baseY + 1, Ink);
        }
        public void FinalOutline()
        {
            bool[,] solid = new bool[W, H];
            for (int y = 0; y < H; y++)
                for (int x = 0; x < W; x++)
                    solid[x, y] = Px[x, y].A > 128;
            int[] dx4 = { 1, -1, 0, 0 };
            int[] dy4 = { 0, 0, 1, -1 };
            for (int y = 1; y < H - 1; y++)
                for (int x = 1; x < W - 1; x++)
                {
                    if (solid[x, y]) continue;
                    for (int k = 0; k < 4; k++)
                        if (solid[x + dx4[k], y + dy4[k]]) { Px[x, y] = Ink; break; }
                }
        }
    }

    private static PixelCanvas DrawClockBrazier()
    {
        var c = new PixelCanvas(128, 128);
        c.GothicPlinth(64, 121, 27, 8, 4, 11);
        c.GothicPlinth(64, 110, 20, 6, 3, 12);
        // Splayed iron tripod + central spindle
        c.InkyLine(48, 104, 54, 77, 2, IronMid, IronHi);
        c.InkyLine(80, 104, 74, 77, 2, IronDark, IronMid);
        c.IronPillar(64, 77, 104, 3, false);
        // Tarnished bronze clockwork gear nestled in tripod
        c.OutlinedRing(64, 92, 9.5, 9.5, 2.2, BronzeDp, BronzeDk, BronzeMd, BronzeHi);
        for (int a = 0; a < 8; a++)
        {
            double ang = a * Math.PI / 4.0;
            int gx = (int)Math.Round(64 + Math.Cos(ang) * 11.5);
            int gy = (int)Math.Round(92 + Math.Sin(ang) * 11.5);
            c.Disk(gx, gy, 2.0, 2.0, Ink);
            c.Disk(gx, gy, 1.3, 1.3, BronzeHi);
        }
        // Forged gothic iron spikes flanking the bowl
        c.InkyLine(41, 61, 33, 47, 1, IronMid, IronHi);
        c.InkyLine(87, 61, 95, 47, 1, IronDark, IronMid);
        // 2.5D Fire Bowl with tarnished bronze toothed rim
        c.GothicBowl(64, 59, 23, 21, true);
        for (int dx = -22; dx <= 22; dx += 6)
        {
            c.Rect(64 + dx - 1, 53, 3, 3, BronzeHi);
            c.Set(64 + dx - 1, 52, Ink); c.Set(64 + dx, 52, Ink); c.Set(64 + dx + 1, 52, Ink);
        }
        // Glowing ember coals + organic layered flames
        c.Disk(64, 59, 17, 3.6, AmbDeep);
        c.Disk(64, 58, 13, 2.6, AmbOut);
        c.DrawOrganicFlame(53, 58, 8, 22, AmbDeep, AmbOut, AmbMid, AmbHi, AmbCore, 2);
        c.DrawOrganicFlame(75, 58, 8, 21, AmbDeep, AmbOut, AmbMid, AmbHi, AmbCore, 5);
        c.DrawOrganicFlame(64, 58, 13, 34, AmbDeep, AmbOut, AmbMid, AmbHi, AmbCore, 1);
        c.FinalOutline();
        return c;
    }

    private static PixelCanvas DrawHourglassTorch()
    {
        var c = new PixelCanvas(128, 128);
        c.GothicPlinth(64, 121, 22, 8, 4, 21);
        c.GothicPlinth(64, 110, 15, 6, 3, 22);
        // Tall gothic iron shaft with tarnished bronze collars
        c.IronPillar(64, 66, 105, 4, false);
        c.BronzeBand(64, 69, 8, 5);
        c.BronzeBand(64, 94, 8, 5);
        // Draped bronze side chains
        c.OutlinedRing(51, 76, 6, 7.5, 1.1, BronzeDp, BronzeDk, BronzeMd, BronzeHi);
        c.OutlinedRing(77, 76, 6, 7.5, 1.1, BronzeDp, BronzeDk, BronzeMd, BronzeHi);
        // Lower & upper lantern cap plates
        c.BorderRect(44, 62, 40, 6, IronMid, IronHi, IronDeep);
        c.BorderRect(44, 24, 40, 6, IronMid, IronHi, IronDeep);
        // Warm glowing hourglass glass & fire core
        c.Disk(64, 37, 11, 8.5, AmbOut);
        c.Disk(64, 37, 8, 6.2, AmbMid);
        c.Disk(64, 36, 5, 4.0, AmbHi);
        c.Disk(64, 54, 11, 8.0, AmbDeep);
        c.Disk(64, 53, 8, 5.8, AmbOut);
        c.Disk(64, 52, 5, 3.8, AmbMid);
        c.DrawOrganicFlame(64, 48, 7, 20, AmbDeep, AmbOut, AmbMid, AmbHi, AmbCore, 4);
        // Ornate iron hourglass struts
        c.IronPillar(48, 28, 63, 2, false);
        c.IronPillar(80, 28, 63, 2, false);
        c.InkyLine(51, 29, 60, 45, 1, IronMid, IronHi);
        c.InkyLine(77, 29, 68, 45, 1, IronDark, IronMid);
        c.InkyLine(51, 61, 60, 45, 1, IronMid, IronHi);
        c.InkyLine(77, 61, 68, 45, 1, IronDark, IronMid);
        // Spiked tarnished bronze solar finial crown
        c.OutlinedRing(64, 17, 8.5, 5.5, 1.8, BronzeDp, BronzeDk, BronzeMd, BronzeSp);
        c.InkyLine(64, 6, 64, 12, 1, BronzeHi, BronzeSp);
        c.InkyLine(53, 12, 57, 16, 1, BronzeMd, BronzeHi);
        c.InkyLine(75, 12, 71, 16, 1, BronzeDk, BronzeMd);
        c.FinalOutline();
        return c;
    }

    private static PixelCanvas DrawSundialCandelabra()
    {
        var c = new PixelCanvas(128, 128);
        c.GothicPlinth(64, 121, 22, 8, 4, 31);
        c.GothicPlinth(64, 110, 14, 6, 3, 32);
        c.IronPillar(64, 46, 105, 3, false);
        c.BronzeBand(64, 92, 6, 4);
        // Sweeping wrought-iron crescent arms with dark ink outline
        for (int pass = 0; pass < 2; pass++)
        {
            for (int t = 0; t <= 44; t++)
            {
                double u = t / 44.0;
                int xL = (int)Math.Round(64 - u * 35);
                int xR = (int)Math.Round(64 + u * 35);
                int y = (int)Math.Round(80 - Math.Sin(u * Math.PI * 0.88) * 26);
                int xL2 = (int)Math.Round(64 - u * 18);
                int xR2 = (int)Math.Round(64 + u * 18);
                int y2 = (int)Math.Round(70 - Math.Sin(u * Math.PI * 0.88) * 20);
                double r = (pass == 0) ? 2.8 : 1.7;
                c.Disk(xL, y, r, r, (pass == 0) ? Ink : IronMid);
                c.Disk(xR, y, r, r, (pass == 0) ? Ink : IronDark);
                c.Disk(xL2, y2, r - 0.2, r - 0.2, (pass == 0) ? Ink : IronHi);
                c.Disk(xR2, y2, r - 0.2, r - 0.2, (pass == 0) ? Ink : IronDark);
            }
        }
        // Central gothic bronze sundial medallion with spikes
        for (int a = 0; a < 8; a++)
        {
            double ang = a * Math.PI / 4.0;
            c.InkyLine(64 + (int)(Math.Cos(ang) * 7), 72 + (int)(Math.Sin(ang) * 7),
                       64 + (int)(Math.Cos(ang) * 13), 72 + (int)(Math.Sin(ang) * 13), 1, BronzeMd, BronzeSp);
        }
        c.Disk(64, 72, 9.2, 9.2, Ink);
        c.Disk(64, 72, 7.6, 7.6, BronzeDk);
        c.Disk(63, 71, 5.5, 5.5, BronzeMd);
        c.Disk(62, 70, 3.0, 3.0, BronzeSp);
        // 5 melted uneven candles + flames
        int[,] candles = { { 29, 58, 15 }, { 46, 52, 17 }, { 64, 46, 19 }, { 82, 52, 17 }, { 99, 58, 15 } };
        for (int i = 0; i < 5; i++)
        {
            int cx = candles[i, 0], cy = candles[i, 1], ch = candles[i, 2];
            c.BronzeBand(cx, cy - 1, 6, 4);
            c.BorderRect(cx - 4, cy - ch - 1, 9, ch + 1, WaxMd, WaxHi, WaxDk);
            c.Rect(cx - 3, cy - ch, 2, ch - 1, WaxHi);
            c.Rect(cx - 5, cy - ch + 2, 2, 5, WaxHi);
            c.Set(cx - 5, cy - ch + 7, Ink);
            c.DrawOrganicFlame(cx, cy - ch - 2, 4, 13, AmbDeep, AmbOut, AmbMid, AmbHi, AmbCore, i * 3 + 1);
        }
        c.FinalOutline();
        return c;
    }

    private static PixelCanvas DrawLunarCenser()
    {
        var c = new PixelCanvas(128, 128);
        c.GothicPlinth(50, 121, 24, 8, 4, 41);
        c.GothicPlinth(50, 110, 17, 6, 3, 42);
        // Tall gothic iron post + scrolled brace
        c.IronPillar(44, 22, 105, 3, false);
        c.BronzeBand(44, 86, 6, 4);
        c.InkyLine(47, 46, 62, 24, 1, IronMid, IronHi);
        // Curved gallows arm
        for (int pass = 0; pass < 2; pass++)
        {
            for (int t = 0; t <= 38; t++)
            {
                double ang = Math.PI + (t / 38.0) * Math.PI;
                int x = (int)Math.Round(63 + Math.Cos(ang) * 19);
                int y = (int)Math.Round(25 + Math.Sin(ang) * 15);
                double r = (pass == 0) ? 3.2 : 2.0;
                c.Disk(x, y, r, r, (pass == 0) ? Ink : ((t < 18) ? IronHi : IronMid));
            }
        }
        // Tarnished bronze crescent finial atop post
        c.Disk(44, 13, 8.2, 8.2, Ink);
        c.Disk(44, 13, 6.8, 6.8, BronzeHi);
        c.Disk(42, 12, 4.5, 4.5, BronzeSp);
        c.Disk(48, 12, 5.8, 5.8, Color.Empty);
        // Hanging chain links
        for (int y = 26; y <= 37; y += 3)
            c.BorderRect(80, y, 5, 3, BronzeMd, BronzeHi, BronzeDp);
        // Hanging gothic lunar lantern censer
        c.BorderRect(72, 38, 21, 5, IronMid, IronHi, IronDeep);
        c.BorderRect(71, 73, 23, 5, IronDark, IronMid, IronDeep);
        c.InkyLine(82, 78, 82, 88, 1, IronMid, IronHi);
        // Glowing spectral cyan wisp inside cage
        c.Disk(82, 57, 11, 14, CynDeep);
        c.Disk(82, 57, 9, 12, CynOut);
        c.DrawOrganicFlame(82, 69, 8, 25, CynDeep, CynOut, CynMid, CynHi, CynCore, 9);
        c.OutlinedRing(82, 57, 12.5, 16, 1.8, IronDeep, IronDark, IronMid, IronHi);
        c.InkyLine(82, 41, 82, 73, 1, IronDark, IronMid);
        c.FinalOutline();
        return c;
    }

    private static PixelCanvas DrawAstralBrazier()
    {
        var c = new PixelCanvas(128, 128);
        c.GothicPlinth(64, 121, 27, 9, 4, 51, CynMid);
        c.GothicPlinth(64, 108, 21, 11, 4, 52, CynHi);
        c.GothicPlinth(64, 93, 15, 10, 3, 53);
        c.BronzeBand(64, 78, 18, 5);
        // Curved horned obsidian-iron prongs
        c.InkyLine(45, 77, 34, 52, 2, IronMid, IronHi);
        c.InkyLine(34, 52, 42, 42, 1, BronzeMd, BronzeSp);
        c.InkyLine(83, 77, 94, 52, 2, IronDark, IronMid);
        c.InkyLine(94, 52, 86, 42, 1, BronzeDk, BronzeHi);
        // 2.5D Astral iron bowl
        c.GothicBowl(64, 60, 21, 19, false);
        // Bruised violet void base & spectral-teal flame
        c.Disk(64, 59, 16, 4.5, AmethDp);
        c.Disk(64, 58, 12, 3.2, AmethMd);
        c.DrawOrganicFlame(53, 58, 7, 22, AmethDp, AmethMd, CynOut, CynHi, CynCore, 12);
        c.DrawOrganicFlame(75, 58, 7, 21, AmethDp, AmethMd, CynOut, CynHi, CynCore, 17);
        c.DrawOrganicFlame(64, 58, 12, 36, CynDeep, CynOut, CynMid, CynHi, CynCore, 14);
        // Floating star sparks
        c.Disk(44, 33, 1.5, 1.5, CynCore);
        c.Disk(84, 29, 1.5, 1.5, AmethHi);
        c.Disk(64, 13, 1.8, 1.8, CynCore);
        c.FinalOutline();
        return c;
    }

    private static PixelCanvas DrawVoidObeliskLamp()
    {
        var c = new PixelCanvas(128, 128);
        c.GothicPlinth(64, 121, 25, 9, 4, 61, CynMid);
        c.GothicPlinth(64, 108, 18, 7, 3, 62);
        // Tapering beveled dark obsidian monolith shaft
        for (int y = 58; y <= 101; y++)
        {
            double t = (y - 58) / 43.0;
            int hw = (int)Math.Round(9 + t * 6);
            c.Set(64 - hw - 1, y, Ink);
            c.Set(64 + hw + 1, y, Ink);
            for (int dx = -hw; dx <= hw; dx++)
            {
                Color col = (y == 58) ? StoneSpec
                          : (dx < -hw * 0.30 ? StoneHi : (dx > hw * 0.35 ? StoneDeep : StoneMid));
                c.Set(64 + dx, y, col);
            }
        }
        // Glowing vertical rune slit recessed in ink
        c.Rect(61, 65, 6, 28, Ink);
        for (int y = 67; y <= 90; y += 3)
        {
            c.Rect(63, y, 2, 2, CynCore);
            c.Set(62, y, CynMid); c.Set(65, y, CynMid);
        }
        // Iron bands + draped chains
        c.BorderRect(50, 64, 28, 5, IronMid, IronHi, IronDeep);
        c.BorderRect(48, 86, 32, 5, IronMid, IronHi, IronDeep);
        c.InkyLine(49, 68, 43, 83, 1, IronDark, IronMid);
        c.InkyLine(79, 68, 85, 83, 1, IronDark, IronMid);
        // Levitating faceted smoky-amethyst void crystal + side splinters
        c.FacetedCrystal(45, 30, 48, 5, AmethDp, AmethDk, AmethMd, AmethHi);
        c.FacetedCrystal(83, 28, 47, 5, AmethDp, AmethDk, AmethMd, AmethHi);
        c.FacetedCrystal(64, 12, 53, 14, AmethDp, AmethDk, AmethMd, AmethHi, CynHi);
        c.FinalOutline();
        return c;
    }

    private static PixelCanvas DrawStarCandelabra()
    {
        var c = new PixelCanvas(128, 128);
        c.GothicPlinth(64, 121, 22, 8, 4, 71);
        c.GothicPlinth(64, 110, 14, 6, 3, 72);
        c.IronPillar(64, 65, 105, 3, false);
        c.BronzeBand(64, 66, 8, 5);
        c.BronzeBand(64, 92, 6, 4);
        // Radiant spectral starlight orb
        c.Disk(64, 41, 11.5, 11.5, CynDeep);
        c.Disk(64, 41, 9.0, 9.0, CynOut);
        c.Disk(64, 41, 6.2, 6.2, CynMid);
        c.Disk(64, 41, 3.8, 3.8, CynHi);
        c.Disk(64, 41, 2.0, 2.0, CynCore);
        c.InkyLine(64, 28, 64, 54, 0, CynCore, CynCore);
        c.InkyLine(51, 41, 77, 41, 0, CynCore, CynCore);
        // Interlocking gothic armillary rings
        c.OutlinedRing(64, 41, 22, 22, 2.0, IronDeep, IronDark, IronMid, IronHi);
        c.OutlinedRing(64, 41, 20, 10, 1.8, BronzeDp, BronzeDk, BronzeMd, BronzeSp);
        c.OutlinedRing(64, 41, 10, 20, 1.8, BronzeDp, BronzeDk, BronzeMd, BronzeSp);
        // 4 cardinal compass spikes
        c.InkyLine(64, 10, 64, 19, 1, BronzeHi, BronzeSp);
        c.InkyLine(33, 41, 42, 41, 1, BronzeHi, BronzeSp);
        c.InkyLine(86, 41, 95, 41, 1, BronzeMd, BronzeHi);
        c.Disk(64, 9, 2.2, 2.2, BronzeSp);
        c.FinalOutline();
        return c;
    }

    private static PixelCanvas DrawEclipseBrazier()
    {
        var c = new PixelCanvas(128, 128);
        c.GothicPlinth(64, 121, 27, 9, 4, 81, CrimMid);
        c.GothicPlinth(64, 108, 21, 20, 4, 82);
        // Recessed dark gothic arch niche framed in bronze
        c.Disk(64, 97, 7.5, 8.0, Ink);
        c.Rect(57, 97, 15, 10, Ink);
        c.OutlinedRing(64, 97, 8.2, 8.6, 1.3, BronzeDp, BronzeDk, BronzeMd, BronzeHi);
        // Bronze rivets
        c.BorderRect(45, 89, 4, 4, BronzeMd, BronzeSp, BronzeDp);
        c.BorderRect(79, 89, 4, 4, BronzeDk, BronzeHi, BronzeDp);
        // Horned obsidian-bronze cradle prongs
        c.InkyLine(44, 79, 33, 53, 2, IronMid, IronHi);
        c.InkyLine(33, 53, 41, 41, 1, BronzeHi, BronzeSp);
        c.InkyLine(84, 79, 95, 53, 2, IronDark, IronMid);
        c.InkyLine(95, 53, 87, 41, 1, BronzeMd, BronzeHi);
        // 2.5D Ritual fire bowl
        c.GothicBowl(64, 62, 22, 19, true);
        // Haunted crimson-rose eclipse flame + pitch-black eclipsed core
        c.Disk(64, 61, 16, 4.0, CrimDeep);
        c.DrawOrganicFlame(53, 61, 8, 23, CrimDeep, CrimOut, CrimMid, CrimHi, CrimCore, 21);
        c.DrawOrganicFlame(75, 61, 8, 23, CrimDeep, CrimOut, CrimMid, CrimHi, CrimCore, 26);
        c.DrawOrganicFlame(64, 61, 14, 38, CrimDeep, CrimOut, CrimMid, CrimHi, CrimCore, 23);
        c.OutlinedRing(64, 45, 7.2, 7.2, 1.5, CrimOut, CrimHi, AmbHi, CrimCore);
        c.Disk(64, 45, 5.8, 5.8, Ink);
        c.FinalOutline();
        return c;
    }

    public static int[,] BuildAtlas(string dstPath, string darkPreviewPath)
    {
        PixelCanvas[] sprites = new PixelCanvas[]
        {
            DrawClockBrazier(), DrawHourglassTorch(), DrawSundialCandelabra(), DrawLunarCenser(),
            DrawAstralBrazier(), DrawVoidObeliskLamp(), DrawStarCandelabra(), DrawEclipseBrazier()
        };

        int cell = 256;
        int outW = cell * 4;
        int outH = cell * 2;
        int[,] bounds = new int[8, 4];

        using (var atlas = new Bitmap(outW, outH, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(atlas))
        {
            g.Clear(Color.Transparent);
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;

            for (int i = 0; i < 8; i++)
            {
                var sc = sprites[i];
                int minX = sc.W, minY = sc.H, maxX = -1, maxY = -1;
                using (var small = new Bitmap(sc.W, sc.H, PixelFormat.Format32bppArgb))
                {
                    for (int y = 0; y < sc.H; y++)
                    {
                        for (int x = 0; x < sc.W; x++)
                        {
                            var px = sc.Px[x, y];
                            if (px.A > 0)
                            {
                                small.SetPixel(x, y, px);
                                if (x < minX) minX = x;
                                if (y < minY) minY = y;
                                if (x > maxX) maxX = x;
                                if (y > maxY) maxY = y;
                            }
                        }
                    }
                    int col = i % 4;
                    int row = i / 4;
                    int ox = col * cell;
                    int oy = row * cell;
                    g.DrawImage(small, new Rectangle(ox, oy, cell, cell), new Rectangle(0, 0, sc.W, sc.H), GraphicsUnit.Pixel);
                    bounds[i, 0] = ox + minX * 2;
                    bounds[i, 1] = oy + minY * 2;
                    bounds[i, 2] = (maxX - minX + 1) * 2;
                    bounds[i, 3] = (maxY - minY + 1) * 2;
                }
            }
            atlas.Save(dstPath, ImageFormat.Png);

            if (!string.IsNullOrEmpty(darkPreviewPath))
            {
                using (var prev = new Bitmap(outW, outH, PixelFormat.Format32bppArgb))
                using (var pg = Graphics.FromImage(prev))
                using (var pen = new Pen(Color.FromArgb(140, 90, 210, 230), 1))
                {
                    pg.Clear(Color.FromArgb(255, 20, 18, 30));
                    pg.DrawImage(atlas, 0, 0, outW, outH);
                    for (int i = 0; i < 8; i++)
                        pg.DrawRectangle(pen, bounds[i, 0], bounds[i, 1], bounds[i, 2] - 1, bounds[i, 3] - 1);
                    prev.Save(darkPreviewPath, ImageFormat.Png);
                }
            }
        }
        return bounds;
    }
}
"@

Add-Type -TypeDefinition $csCode -ReferencedAssemblies System.Drawing
New-Item -ItemType Directory -Force -Path $PreviewDir | Out-Null

$dstPng = Join-Path $ProjectRoot "assets\map\arcana_25d\castle_lights.png"
$previewPng = Join-Path $PreviewDir "preview_castle_lights.png"
$bounds = [GothicLightArtistV2]::BuildAtlas($dstPng, $previewPng)

$keys = @("clock_brazier","hourglass_torch","sundial_candelabra","lunar_censer","astral_brazier","void_obelisk_lamp","star_candelabra","eclipse_brazier")
Write-Output "=== CASTLE_LIGHTS PARTS ==="
for ($i = 0; $i -lt $keys.Length; $i++) {
    Write-Output ('"{0}": Rect2({1},{2},{3},{4}),' -f $keys[$i], $bounds[$i,0], $bounds[$i,1], $bounds[$i,2], $bounds[$i,3])
}
Write-Output "CASTLE_LIGHTS_GENERATED_OK"
