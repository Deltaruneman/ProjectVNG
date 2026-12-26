param(
    [string]$RawDir = "C:\Users\Ikari\.gemini\antigravity\brain\81b5e85e-566a-4ade-83bd-cd7a7fe52b2d",
    [string]$ProjectRoot = "d:\ProjectVNG",
    [string]$PreviewDir = "C:\Users\Ikari\.gemini\antigravity\brain\81b5e85e-566a-4ade-83bd-cd7a7fe52b2d\scratch\previews"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$csCode = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class DarkTimeSpaceProcessor
{
    public static int[,] ExtractGridSheet(
        string srcPath,
        string dstPath,
        int cols,
        int rows,
        HashSet<int> hollowCells,
        string darkPreviewPath,
        double brightMult,
        double satMult)
    {
        using (var srcBmp = new Bitmap(srcPath))
        using (var work = new Bitmap(srcBmp.Width, srcBmp.Height, PixelFormat.Format32bppArgb))
        {
            using (var g = Graphics.FromImage(work))
            {
                g.DrawImage(srcBmp, 0, 0, srcBmp.Width, srcBmp.Height);
            }

            int w = work.Width;
            int h = work.Height;
            var rect = new Rectangle(0, 0, w, h);
            var data = work.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
            int stride = Math.Abs(data.Stride);
            byte[] buf = new byte[stride * h];
            Marshal.Copy(data.Scan0, buf, 0, buf.Length);

            int cellW = w / cols;
            int cellH = h / rows;
            int[,] bounds = new int[cols * rows, 4];

            int[] dx4 = { 1, -1, 0, 0 };
            int[] dy4 = { 0, 0, 1, -1 };
            int[] dx8 = { 1, -1, 0, 0, 1, 1, -1, -1 };
            int[] dy8 = { 0, 0, 1, -1, 1, -1, 1, -1 };

            for (int r = 0; r < rows; r++)
            {
                for (int c = 0; c < cols; c++)
                {
                    int itemIdx = r * cols + c;
                    int x0 = c * cellW;
                    int y0 = r * cellH;
                    int x1 = (c == cols - 1) ? w : (c + 1) * cellW;
                    int y1 = (r == rows - 1) ? h : (r + 1) * cellH;
                    int cw = x1 - x0;
                    int ch = y1 - y0;

                    bool[] bg = new bool[cw * ch];
                    var q = new Queue<int>();

                    Action<int, int> enqueueEdgeWhite = (lx, ly) =>
                    {
                        int idx = ly * cw + lx;
                        if (bg[idx]) return;
                        int off = (y0 + ly) * stride + (x0 + lx) * 4;
                        int b = buf[off], g = buf[off + 1], rd = buf[off + 2];
                        int mn = Math.Min(rd, Math.Min(g, b));
                        int mx = Math.Max(rd, Math.Max(g, b));
                        if (mn >= 210 && (mx - mn) <= 32)
                        {
                            bg[idx] = true;
                            q.Enqueue(idx);
                        }
                    };

                    for (int lx = 0; lx < cw; lx++)
                    {
                        enqueueEdgeWhite(lx, 0);
                        enqueueEdgeWhite(lx, ch - 1);
                    }
                    for (int ly = 0; ly < ch; ly++)
                    {
                        enqueueEdgeWhite(0, ly);
                        enqueueEdgeWhite(cw - 1, ly);
                    }

                    // Seed enclosed pure-white background holes (e.g., gear spokes, astrolabe rings,
                    // tripod gaps, iron chains, planet rings, and portal arc gaps).
                    for (int ly = 1; ly < ch - 1; ly++)
                    {
                        for (int lx = 1; lx < cw - 1; lx++)
                        {
                            int idx = ly * cw + lx;
                            if (bg[idx]) continue;
                            int off = (y0 + ly) * stride + (x0 + lx) * 4;
                            int b = buf[off], g = buf[off + 1], rd = buf[off + 2];
                            int mn = Math.Min(rd, Math.Min(g, b));
                            int mx = Math.Max(rd, Math.Max(g, b));
                            if (mn >= 234 && (mx - mn) <= 14)
                            {
                                bg[idx] = true;
                                q.Enqueue(idx);
                            }
                        }
                    }

                    while (q.Count > 0)
                    {
                        int cur = q.Dequeue();
                        int lx = cur % cw;
                        int ly = cur / cw;
                        for (int k = 0; k < 4; k++)
                        {
                            int nx = lx + dx4[k];
                            int ny = ly + dy4[k];
                            if (nx < 0 || nx >= cw || ny < 0 || ny >= ch) continue;
                            int nidx = ny * cw + nx;
                            if (bg[nidx]) continue;
                            int off = (y0 + ny) * stride + (x0 + nx) * 4;
                            int b = buf[off], g = buf[off + 1], rd = buf[off + 2];
                            int mn = Math.Min(rd, Math.Min(g, b));
                            int mx = Math.Max(rd, Math.Max(g, b));
                            if (mn >= 202 && (mx - mn) <= 34)
                            {
                                bg[nidx] = true;
                                q.Enqueue(nidx);
                            }
                        }
                    }

                    // 2 passes of fringe cleanup along transparent boundary
                    for (int pass = 0; pass < 2; pass++)
                    {
                        var remove = new List<int>();
                        for (int ly = 0; ly < ch; ly++)
                        {
                            for (int lx = 0; lx < cw; lx++)
                            {
                                int idx = ly * cw + lx;
                                if (bg[idx]) continue;
                                bool adjBg = false;
                                for (int k = 0; k < 8; k++)
                                {
                                    int nx = lx + dx8[k];
                                    int ny = ly + dy8[k];
                                    if (nx < 0 || nx >= cw || ny < 0 || ny >= ch || bg[ny * cw + nx])
                                    {
                                        adjBg = true;
                                        break;
                                    }
                                }
                                if (!adjBg) continue;
                                int off = (y0 + ly) * stride + (x0 + lx) * 4;
                                int b = buf[off], g = buf[off + 1], rd = buf[off + 2];
                                int lum = (rd * 299 + g * 587 + b * 114) / 1000;
                                int sat = Math.Max(rd, Math.Max(g, b)) - Math.Min(rd, Math.Min(g, b));
                                if (lum >= 165 && sat <= 42)
                                {
                                    remove.Add(idx);
                                }
                            }
                        }
                        foreach (int idx in remove) bg[idx] = true;
                    }

                    int minX = cw, minY = ch, maxX = -1, maxY = -1;
                    for (int ly = 0; ly < ch; ly++)
                    {
                        for (int lx = 0; lx < cw; lx++)
                        {
                            int idx = ly * cw + lx;
                            int off = (y0 + ly) * stride + (x0 + lx) * 4;
                            if (bg[idx])
                            {
                                buf[off] = 0; buf[off + 1] = 0; buf[off + 2] = 0; buf[off + 3] = 0;
                            }
                            else
                            {
                                bool adjBg = false;
                                for (int k = 0; k < 4; k++)
                                {
                                    int nx = lx + dx4[k];
                                    int ny = ly + dy4[k];
                                    if (nx < 0 || nx >= cw || ny < 0 || ny >= ch || bg[ny * cw + nx])
                                    {
                                        adjBg = true;
                                        break;
                                    }
                                }
                                double b = buf[off] / 255.0;
                                double g = buf[off + 1] / 255.0;
                                double rd = buf[off + 2] / 255.0;
                                bool isGlow = (rd > 0.72 && g > 0.36 && b < 0.38 && (rd - b) > 0.35)
                                           || (b > 0.58 && g > 0.58 && rd < 0.48)
                                           || (rd > 0.62 && b > 0.45 && g < 0.40);
                                if (!isGlow)
                                {
                                    double lum = 0.299 * rd + 0.587 * g + 0.114 * b;
                                    rd = lum + (rd - lum) * satMult;
                                    g  = lum + (g  - lum) * satMult;
                                    b  = lum + (b  - lum) * satMult;
                                    rd *= brightMult;
                                    g  *= brightMult;
                                    b  *= brightMult;
                                }
                                if (adjBg)
                                {
                                    double lum = 0.299 * rd + 0.587 * g + 0.114 * b;
                                    if (lum > 0.42)
                                    {
                                        rd = rd * 0.42 + 0.06 * 0.58;
                                        g  = g  * 0.42 + 0.05 * 0.58;
                                        b  = b  * 0.42 + 0.09 * 0.58;
                                    }
                                }
                                buf[off]     = ClampByte((int)(b * 255.0));
                                buf[off + 1] = ClampByte((int)(g * 255.0));
                                buf[off + 2] = ClampByte((int)(rd * 255.0));
                                buf[off + 3] = 255;

                                if (lx < minX) minX = lx;
                                if (ly < minY) minY = ly;
                                if (lx > maxX) maxX = lx;
                                if (ly > maxY) maxY = ly;
                            }
                        }
                    }

                    if (maxX >= minX && maxY >= minY)
                    {
                        bounds[itemIdx, 0] = x0 + minX;
                        bounds[itemIdx, 1] = y0 + minY;
                        bounds[itemIdx, 2] = maxX - minX + 1;
                        bounds[itemIdx, 3] = maxY - minY + 1;
                    }
                }
            }

            Marshal.Copy(buf, 0, data.Scan0, buf.Length);
            work.UnlockBits(data);
            work.Save(dstPath, ImageFormat.Png);

            if (!string.IsNullOrEmpty(darkPreviewPath))
            {
                using (var prev = new Bitmap(w, h, PixelFormat.Format32bppArgb))
                using (var g = Graphics.FromImage(prev))
                using (var pen = new Pen(Color.FromArgb(140, 90, 210, 230), 1))
                {
                    g.Clear(Color.FromArgb(255, 20, 18, 30));
                    g.DrawImage(work, 0, 0, w, h);
                    for (int i = 0; i < cols * rows; i++)
                    {
                        if (bounds[i, 2] > 0 && bounds[i, 3] > 0)
                            g.DrawRectangle(pen, bounds[i, 0], bounds[i, 1], bounds[i, 2] - 1, bounds[i, 3] - 1);
                    }
                    prev.Save(darkPreviewPath, ImageFormat.Png);
                }
            }
            return bounds;
        }
    }

    public static int[,] ComposeSpaceAtlas(
        string origSpacePath,
        string extracted3x4Path,
        int[,] extractedBounds,
        string dstPath,
        string darkPreviewPath)
    {
        // Build a clean 4x4 1254x1254 atlas preserving original Row 0 (Astral Regent) bit-for-bit,
        // and placing the 12 newly extracted Space Castle sprites cleanly into Rows 1-3.
        int outW = 1254;
        int outH = 1254;
        int cellW = outW / 4; // 313
        int cellH = outH / 4; // 313
        int[,] finalBounds = new int[12, 4];

        using (var orig = new Bitmap(origSpacePath))
        using (var ext = new Bitmap(extracted3x4Path))
        using (var canvas = new Bitmap(outW, outH, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(canvas))
        {
            g.Clear(Color.Transparent);
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;

            // Preserve top row (y=0..300) from original space.png verbatim
            g.DrawImage(orig, new Rectangle(0, 0, outW, 300), new Rectangle(0, 0, orig.Width, 300), GraphicsUnit.Pixel);

            int pad = 10;
            for (int r = 0; r < 3; r++)
            {
                for (int c = 0; c < 4; c++)
                {
                    int idx = r * 4 + c;
                    int sx = extractedBounds[idx, 0];
                    int sy = extractedBounds[idx, 1];
                    int sw = extractedBounds[idx, 2];
                    int sh = extractedBounds[idx, 3];
                    if (sw <= 0 || sh <= 0) continue;

                    int dstRow = r + 1;
                    int cellX = c * cellW;
                    int cellY = dstRow * cellH;
                    int availW = cellW - pad * 2;
                    int availH = cellH - pad * 2;
                    double scale = Math.Min((double)availW / sw, (double)availH / sh);
                    int dw = Math.Max(1, (int)Math.Round(sw * scale));
                    int dh = Math.Max(1, (int)Math.Round(sh * scale));
                    int dx = cellX + (cellW - dw) / 2;
                    int dy = cellY + (cellH - dh) / 2;

                    g.DrawImage(ext, new Rectangle(dx, dy, dw, dh), new Rectangle(sx, sy, sw, sh), GraphicsUnit.Pixel);
                    finalBounds[idx, 0] = dx;
                    finalBounds[idx, 1] = dy;
                    finalBounds[idx, 2] = dw;
                    finalBounds[idx, 3] = dh;
                }
            }

            canvas.Save(dstPath, ImageFormat.Png);

            if (!string.IsNullOrEmpty(darkPreviewPath))
            {
                using (var prev = new Bitmap(outW, outH, PixelFormat.Format32bppArgb))
                using (var pg = Graphics.FromImage(prev))
                using (var pen = new Pen(Color.FromArgb(140, 90, 210, 230), 1))
                {
                    pg.Clear(Color.FromArgb(255, 16, 15, 26));
                    pg.DrawImage(canvas, 0, 0, outW, outH);
                    for (int i = 0; i < 12; i++)
                    {
                        if (finalBounds[i, 2] > 0 && finalBounds[i, 3] > 0)
                            pg.DrawRectangle(pen, finalBounds[i, 0], finalBounds[i, 1], finalBounds[i, 2] - 1, finalBounds[i, 3] - 1);
                    }
                    prev.Save(darkPreviewPath, ImageFormat.Png);
                }
            }
        }
        return finalBounds;
    }

    public static void ComposeHorizons(
        string origHorizonsPath,
        string rawCastleHorizonPath,
        string rawSummitHorizonPath,
        string dstHorizonsPath,
        string previewPath)
    {
        using (var orig = new Bitmap(origHorizonsPath))
        using (var outBmp = new Bitmap(1536, 1024, PixelFormat.Format24bppRgb))
        using (var g = Graphics.FromImage(outBmp))
        {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;

            // Preserve Bands 0 (Basement, y=0..255) and 1 (Garden, y=256..511) bit-for-bit!
            g.DrawImage(orig, new Rectangle(0, 0, 1536, 512), new Rectangle(0, 0, 1536, 512), GraphicsUnit.Pixel);

            // Band 2 (Time Castle): crop x=11%..84% (removes foreground left/right arch frames),
            // mirror matching left edge outward to the left & matching right edge outward to the right
            // so EVERY seam is pixel-continuous and the clock face stays 100% circular!
            using (var src = new Bitmap(rawCastleHorizonPath))
            {
                int cropY = (int)Math.Round(src.Height * 0.02);
                int cropH = (int)Math.Round(src.Height * 0.78);
                int mainX = (int)Math.Round(src.Width * 0.11);
                int mainW = (int)Math.Round(src.Width * 0.73);
                int dstW = (int)Math.Round(mainW * (256.0 / cropH));
                int centerX = (1536 - dstW) / 2;

                g.DrawImage(src, new Rectangle(centerX, 512, dstW, 256), new Rectangle(mainX, cropY, mainW, cropH), GraphicsUnit.Pixel);

                // Left wing: mirror left 30% of main (x=11%..41%) so column mainX meets mainX seamlessly
                int lwX = mainX;
                int lwW = (int)Math.Round(src.Width * 0.30);
                int lwDst = (int)Math.Round(lwW * (256.0 / cropH));
                int curX = centerX;
                bool flip = true;
                while (curX > 0)
                {
                    int tx = curX - lwDst;
                    if (flip)
                        g.DrawImage(src, new Rectangle(tx + lwDst, 512, -lwDst, 256), new Rectangle(lwX, cropY, lwW, cropH), GraphicsUnit.Pixel);
                    else
                        g.DrawImage(src, new Rectangle(tx, 512, lwDst, 256), new Rectangle(lwX, cropY, lwW, cropH), GraphicsUnit.Pixel);
                    curX = tx;
                    flip = !flip;
                }

                // Right wing: mirror right 14% of main (x=70%..84%) outward seamlessly
                int rwX = (int)Math.Round(src.Width * 0.70);
                int rwW = (mainX + mainW) - rwX;
                int rwDst = (int)Math.Round(rwW * (256.0 / cropH));
                curX = centerX + dstW;
                flip = true;
                while (curX < 1536)
                {
                    if (flip)
                        g.DrawImage(src, new Rectangle(curX + rwDst, 512, -rwDst, 256), new Rectangle(rwX, cropY, rwW, cropH), GraphicsUnit.Pixel);
                    else
                        g.DrawImage(src, new Rectangle(curX, 512, rwDst, 256), new Rectangle(rwX, cropY, rwW, cropH), GraphicsUnit.Pixel);
                    curX += rwDst;
                    flip = !flip;
                }
            }

            // Band 3 (Summit): single 1:1 circular eclipsed sun centered cleanly in the 16:9 viewport,
            // with pixel-continuous mirrored left edge (x=0..18%, no sun) and right edge (x=58%..100%, no sun).
            using (var src = new Bitmap(rawSummitHorizonPath))
            {
                int cropY = (int)Math.Round(src.Height * 0.02);
                int cropH = (int)Math.Round(src.Height * 0.96);
                int dstW = (int)Math.Round(src.Width * (256.0 / cropH));
                // Center the eclipsed sun (~30% across src) near x=715
                int centerX = 715 - (int)Math.Round(dstW * 0.30);

                g.DrawImage(src, new Rectangle(centerX, 768, dstW, 256), new Rectangle(0, cropY, src.Width, cropH), GraphicsUnit.Pixel);

                // Left wing: mirror x=0..18% seamlessly (column 0 meets column 0)
                int lwW = (int)Math.Round(src.Width * 0.18);
                int lwDst = (int)Math.Round(lwW * (256.0 / cropH));
                int curX = centerX;
                bool flip = true;
                while (curX > 0)
                {
                    int tx = curX - lwDst;
                    if (flip)
                        g.DrawImage(src, new Rectangle(tx + lwDst, 768, -lwDst, 256), new Rectangle(0, cropY, lwW, cropH), GraphicsUnit.Pixel);
                    else
                        g.DrawImage(src, new Rectangle(tx, 768, lwDst, 256), new Rectangle(0, cropY, lwW, cropH), GraphicsUnit.Pixel);
                    curX = tx;
                    flip = !flip;
                }

                // Right wing: mirror x=58%..100% seamlessly (column W-1 meets column W-1)
                int rwX = (int)Math.Round(src.Width * 0.58);
                int rwW = src.Width - rwX;
                int rwDst = (int)Math.Round(rwW * (256.0 / cropH));
                curX = centerX + dstW;
                flip = true;
                while (curX < 1536)
                {
                    if (flip)
                        g.DrawImage(src, new Rectangle(curX + rwDst, 768, -rwDst, 256), new Rectangle(rwX, cropY, rwW, cropH), GraphicsUnit.Pixel);
                    else
                        g.DrawImage(src, new Rectangle(curX, 768, rwDst, 256), new Rectangle(rwX, cropY, rwW, cropH), GraphicsUnit.Pixel);
                    curX += rwDst;
                    flip = !flip;
                }
            }

            outBmp.Save(dstHorizonsPath, ImageFormat.Png);
            if (!string.IsNullOrEmpty(previewPath))
                outBmp.Save(previewPath, ImageFormat.Png);
        }
    }

    private static byte ClampByte(int v)
    {
        if (v < 0) return 0;
        if (v > 255) return 255;
        return (byte)v;
    }
}
"@

Add-Type -TypeDefinition $csCode -ReferencedAssemblies System.Drawing
New-Item -ItemType Directory -Force -Path $PreviewDir | Out-Null

$rawTime = Join-Path $RawDir "raw_time_castle_props_1798257380142.jpg"
$rawSpace = Join-Path $RawDir "raw_space_castle_props_1798257380069.jpg"
$rawHorizCastle = Join-Path $RawDir "raw_horizon_time_castle_1798257383092.jpg"
$rawHorizSummit = Join-Path $RawDir "raw_horizon_summit_v2_1798257395871.jpg"

$arcanaDir = Join-Path $ProjectRoot "assets\map\arcana_25d"
$spacePng = Join-Path $ProjectRoot "levels\level_1\space_castle\space.png"
$backupDir = Join-Path $PreviewDir "backups"
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null

foreach ($pair in @(
    @((Join-Path $arcanaDir "time_castle.png"), (Join-Path $backupDir "time_castle.orig.png")),
    @((Join-Path $arcanaDir "horizons.png"),    (Join-Path $backupDir "horizons.orig.png")),
    @($spacePng,                                (Join-Path $backupDir "space.orig.png"))
)) {
    if (-not (Test-Path $pair[1])) { Copy-Item $pair[0] $pair[1] }
}

# 1. Process Time Castle 4x4 atlas
$hollowTime = New-Object 'System.Collections.Generic.HashSet[int]'
[void]$hollowTime.Add(10) # gear
[void]$hollowTime.Add(11) # halo
$timeDst = Join-Path $arcanaDir "time_castle.png"
$timeBounds = [DarkTimeSpaceProcessor]::ExtractGridSheet(
    $rawTime, $timeDst, 4, 4, $hollowTime,
    (Join-Path $PreviewDir "preview_time_castle.png"),
    0.88, 0.90)

$timeKeys = @("sun_column","long_clock","sand","bench","moon_column","orrery","telescope","cabinet","sun","moon","gear","halo","amber","cyan","scrap","carpet")
Write-Output "=== TIME_CASTLE PARTS ==="
for ($i = 0; $i -lt $timeKeys.Length; $i++) {
    Write-Output ('"{0}": Rect2({1},{2},{3},{4}),' -f $timeKeys[$i], $timeBounds[$i,0], $timeBounds[$i,1], $timeBounds[$i,2], $timeBounds[$i,3])
}

# 2. Process Space Castle 4x3 extracted sheet + compose into 4x4 space.png (preserving Row 0!)
$hollowSpace = New-Object 'System.Collections.Generic.HashSet[int]'
$spaceTmp = Join-Path $PreviewDir "space_3x4_extracted.png"
$spaceExtBounds = [DarkTimeSpaceProcessor]::ExtractGridSheet(
    $rawSpace, $spaceTmp, 4, 3, $hollowSpace,
    (Join-Path $PreviewDir "preview_space_3x4.png"),
    0.88, 0.90)

$spaceFinalBounds = [DarkTimeSpaceProcessor]::ComposeSpaceAtlas(
    (Join-Path $backupDir "space.orig.png"),
    $spaceTmp, $spaceExtBounds,
    $spacePng,
    (Join-Path $PreviewDir "preview_space_final.png"))

$spaceKeys = @("spire","arch","crystal","banner","blue","pink","orb","star","seal","isle","planet","treasure")
Write-Output "=== SPACE_CASTLE CUTS ==="
for ($i = 0; $i -lt $spaceKeys.Length; $i++) {
    Write-Output ('"{0}": Rect2({1},{2},{3},{4}),' -f $spaceKeys[$i], $spaceFinalBounds[$i,0], $spaceFinalBounds[$i,1], $spaceFinalBounds[$i,2], $spaceFinalBounds[$i,3])
}

# 3. Compose horizons.png (preserving Band 0 Basement & Band 1 Garden bit-for-bit!)
[DarkTimeSpaceProcessor]::ComposeHorizons(
    (Join-Path $backupDir "horizons.orig.png"),
    $rawHorizCastle, $rawHorizSummit,
    (Join-Path $arcanaDir "horizons.png"),
    (Join-Path $PreviewDir "preview_horizons.png"))

Write-Output "DARK_TIME_SPACE_ART_PROCESSED_OK"
