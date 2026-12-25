param(
    [string]$RawDir = "C:\Users\Ikari\.gemini\antigravity\brain\bc99277e-9045-4efb-a96c-b9231f27659c",
    [string]$ProjectRoot = "d:\ProjectVNG",
    [string]$PreviewDir = "C:\Users\Ikari\.gemini\antigravity\brain\bc99277e-9045-4efb-a96c-b9231f27659c\scratch"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$csCode = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class DarkMedievalProcessor
{
    public static int[,] ExtractGridSheet(string srcPath, string dstPath, int cols, int rows, string previewPath)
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
            byte[] buf = new byte[Math.Abs(data.Stride) * h];
            Marshal.Copy(data.Scan0, buf, 0, buf.Length);
            int stride = Math.Abs(data.Stride);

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
                    int x0 = c * cellW;
                    int y0 = r * cellH;
                    int x1 = (c == cols - 1) ? w : (c + 1) * cellW;
                    int y1 = (r == rows - 1) ? h : (r + 1) * cellH;
                    int cw = x1 - x0;
                    int ch = y1 - y0;

                    bool[] bg = new bool[cw * ch];
                    var q = new Queue<int>();

                    Action<int, int> enqueueIfWhite = (lx, ly) =>
                    {
                        int idx = ly * cw + lx;
                        if (bg[idx]) return;
                        int off = (y0 + ly) * stride + (x0 + lx) * 4;
                        int b = buf[off], g = buf[off + 1], rd = buf[off + 2];
                        int mn = Math.Min(rd, Math.Min(g, b));
                        int mx = Math.Max(rd, Math.Max(g, b));
                        if (mn >= 210 && (mx - mn) <= 30)
                        {
                            bg[idx] = true;
                            q.Enqueue(idx);
                        }
                    };

                    for (int lx = 0; lx < cw; lx++)
                    {
                        enqueueIfWhite(lx, 0);
                        enqueueIfWhite(lx, ch - 1);
                    }
                    for (int ly = 0; ly < ch; ly++)
                    {
                        enqueueIfWhite(0, ly);
                        enqueueIfWhite(cw - 1, ly);
                    }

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
                            if (mn >= 236 && (mx - mn) <= 12)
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
                            if (mn >= 204 && (mx - mn) <= 32)
                            {
                                bg[nidx] = true;
                                q.Enqueue(nidx);
                            }
                        }
                    }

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
                                if (lum >= 168 && sat <= 38)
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
                                int b = buf[off], g = buf[off + 1], rd = buf[off + 2];
                                bool isFlame = (rd > 185 && g > 95 && b < 95 && (rd - b) > 95);
                                if (!isFlame)
                                {
                                    rd = ClampByte((int)(rd * 0.88));
                                    g  = ClampByte((int)(g  * 0.87));
                                    b  = ClampByte((int)(b  * 0.90));
                                }
                                if (adjBg)
                                {
                                    int lum = (rd * 299 + g * 587 + b * 114) / 1000;
                                    if (lum > 110)
                                    {
                                        rd = (int)(rd * 0.45 + 18 * 0.55);
                                        g  = (int)(g  * 0.45 + 15 * 0.55);
                                        b  = (int)(b  * 0.45 + 22 * 0.55);
                                    }
                                }
                                buf[off] = (byte)b;
                                buf[off + 1] = (byte)g;
                                buf[off + 2] = (byte)rd;
                                buf[off + 3] = 255;

                                if (lx < minX) minX = lx;
                                if (ly < minY) minY = ly;
                                if (lx > maxX) maxX = lx;
                                if (ly > maxY) maxY = ly;
                            }
                        }
                    }

                    int itemIdx = r * cols + c;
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
            return bounds;
        }
    }

    public static void ConvertOpaqueToPng(string srcPath, string dstPath, double brightnessScale, double satScale)
    {
        using (var srcBmp = new Bitmap(srcPath))
        using (var work = new Bitmap(srcBmp.Width, srcBmp.Height, PixelFormat.Format24bppRgb))
        {
            using (var g = Graphics.FromImage(work))
            {
                g.DrawImage(srcBmp, 0, 0, srcBmp.Width, srcBmp.Height);
            }
            if (Math.Abs(brightnessScale - 1.0) > 0.001 || Math.Abs(satScale - 1.0) > 0.001)
            {
                int w = work.Width, h = work.Height;
                var rect = new Rectangle(0, 0, w, h);
                var data = work.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format24bppRgb);
                int stride = Math.Abs(data.Stride);
                byte[] buf = new byte[stride * h];
                Marshal.Copy(data.Scan0, buf, 0, buf.Length);
                for (int y = 0; y < h; y++)
                {
                    int row = y * stride;
                    for (int x = 0; x < w; x++)
                    {
                        int off = row + x * 3;
                        double b = buf[off] / 255.0;
                        double g = buf[off + 1] / 255.0;
                        double r = buf[off + 2] / 255.0;
                        double lum = 0.299 * r + 0.587 * g + 0.114 * b;
                        r = lum + (r - lum) * satScale;
                        g = lum + (g - lum) * satScale;
                        b = lum + (b - lum) * satScale;
                        r *= brightnessScale;
                        g *= brightnessScale;
                        b *= brightnessScale;
                        buf[off]     = ClampByte((int)(b * 255.0));
                        buf[off + 1] = ClampByte((int)(g * 255.0));
                        buf[off + 2] = ClampByte((int)(r * 255.0));
                    }
                }
                Marshal.Copy(buf, 0, data.Scan0, buf.Length);
                work.UnlockBits(data);
            }
            work.Save(dstPath, ImageFormat.Png);
        }
    }

    public static void GradeDarkMedievalSheet(string srcPath, string dstPath, double satMult, double brightMult, double gamma, bool coolBias)
    {
        using (var srcBmp = new Bitmap(srcPath))
        using (var work = new Bitmap(srcBmp.Width, srcBmp.Height, PixelFormat.Format32bppArgb))
        {
            using (var g = Graphics.FromImage(work))
            {
                g.DrawImage(srcBmp, 0, 0, srcBmp.Width, srcBmp.Height);
            }
            int w = work.Width, h = work.Height;
            var rect = new Rectangle(0, 0, w, h);
            var data = work.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
            int stride = Math.Abs(data.Stride);
            byte[] buf = new byte[stride * h];
            Marshal.Copy(data.Scan0, buf, 0, buf.Length);

            for (int y = 0; y < h; y++)
            {
                int row = y * stride;
                for (int x = 0; x < w; x++)
                {
                    int off = row + x * 4;
                    byte a = buf[off + 3];
                    if (a == 0) continue;
                    double b = buf[off] / 255.0;
                    double g = buf[off + 1] / 255.0;
                    double r = buf[off + 2] / 255.0;

                    double lum = 0.299 * r + 0.587 * g + 0.114 * b;
                    if (lum < 0.13)
                    {
                        buf[off]     = ClampByte((int)(b * 215.0));
                        buf[off + 1] = ClampByte((int)(g * 210.0));
                        buf[off + 2] = ClampByte((int)(r * 215.0));
                        continue;
                    }

                    bool isFire = (r > 0.72 && g > 0.30 && b < 0.34 && (r - b) > 0.42);
                    if (isFire)
                    {
                        r = Math.Min(1.0, r * 0.84);
                        g = Math.Min(1.0, g * 0.72);
                        b = Math.Min(1.0, b * 0.55);
                        buf[off]     = ClampByte((int)(b * 255.0));
                        buf[off + 1] = ClampByte((int)(g * 255.0));
                        buf[off + 2] = ClampByte((int)(r * 255.0));
                        continue;
                    }

                    double localSat = satMult;
                    double localBright = brightMult;
                    if (g > r * 1.15 && g > b * 1.15)
                    {
                        localSat *= 0.68;
                        localBright *= 0.84;
                    }
                    else if (b > 0.65 && g > 0.60 && r < 0.45)
                    {
                        localSat *= 0.58;
                        localBright *= 0.78;
                    }
                    else if (r > 0.65 && b > 0.55 && g < 0.55)
                    {
                        localSat *= 0.58;
                        localBright *= 0.78;
                    }

                    r = lum + (r - lum) * localSat;
                    g = lum + (g - lum) * localSat;
                    b = lum + (b - lum) * localSat;

                    double newLum = Math.Pow(Math.Max(0.0, lum), gamma) * localBright;
                    double ratio = (lum > 0.001) ? (newLum / lum) : 0.0;
                    r *= ratio;
                    g *= ratio;
                    b *= ratio;

                    if (coolBias)
                    {
                        r *= 0.96;
                        g *= 0.95;
                        b *= 1.03;
                    }

                    buf[off]     = ClampByte((int)(b * 255.0));
                    buf[off + 1] = ClampByte((int)(g * 255.0));
                    buf[off + 2] = ClampByte((int)(r * 255.0));
                }
            }

            Marshal.Copy(buf, 0, data.Scan0, buf.Length);
            work.UnlockBits(data);
            work.Save(dstPath, ImageFormat.Png);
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
$backupDir = Join-Path $PreviewDir "orig_atlases"
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null

$arcanaDir = Join-Path $ProjectRoot "assets\map\arcana_25d"
$spacePng = Join-Path $ProjectRoot "levels\level_1\space_castle\space.png"

$rawRim = (Get-ChildItem $RawDir -Filter "raw_medieval_rim_*.jpg" | Select-Object -First 1).FullName
$rawProps = (Get-ChildItem $RawDir -Filter "raw_medieval_props_*.jpg" | Select-Object -First 1).FullName
$rawGrounds = (Get-ChildItem $RawDir -Filter "raw_medieval_grounds_*.jpg" | Select-Object -First 1).FullName

[DarkMedievalProcessor]::ExtractGridSheet($rawRim,   (Join-Path $arcanaDir "rim.png"),            4, 4, "") | Out-Null
[DarkMedievalProcessor]::ExtractGridSheet($rawProps, (Join-Path $arcanaDir "medieval_props.png"), 4, 4, "") | Out-Null
[DarkMedievalProcessor]::ConvertOpaqueToPng($rawGrounds, (Join-Path $arcanaDir "grounds.png"), 1.08, 0.94)
# Original horizons.png is intentionally preserved per user request.

[DarkMedievalProcessor]::GradeDarkMedievalSheet((Join-Path $backupDir "props.png"),        (Join-Path $arcanaDir "props.png"),        0.52, 0.68, 1.28, $true)
[DarkMedievalProcessor]::GradeDarkMedievalSheet((Join-Path $backupDir "details.png"),      (Join-Path $arcanaDir "details.png"),      0.50, 0.66, 1.30, $true)
[DarkMedievalProcessor]::GradeDarkMedievalSheet((Join-Path $backupDir "landmarks.png"),    (Join-Path $arcanaDir "landmarks.png"),    0.52, 0.68, 1.28, $true)
[DarkMedievalProcessor]::GradeDarkMedievalSheet((Join-Path $backupDir "architecture.png"), (Join-Path $arcanaDir "architecture.png"), 0.48, 0.66, 1.30, $true)
[DarkMedievalProcessor]::GradeDarkMedievalSheet((Join-Path $backupDir "time_castle.png"),  (Join-Path $arcanaDir "time_castle.png"),  0.54, 0.68, 1.26, $true)
[DarkMedievalProcessor]::GradeDarkMedievalSheet((Join-Path $backupDir "space.png"),        $spacePng,                                 0.58, 0.72, 1.22, $true)

Write-Output "ATLASES_RESTORED_OK"
