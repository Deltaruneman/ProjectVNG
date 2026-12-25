param(
    [string]$MinimapSrc = "C:\Users\Ikari\.gemini\antigravity\brain\6fe82fc1-9623-443b-a65f-16e1928af360\minimap_border_frame_v2_1798176162740.jpg",
    [string]$WorldmapSrc = "C:\Users\Ikari\.gemini\antigravity\brain\6fe82fc1-9623-443b-a65f-16e1928af360\world_map_panel_border_frame_1798176140651.jpg",
    [string]$IconsSrc = "C:\Users\Ikari\.gemini\antigravity\brain\6fe82fc1-9623-443b-a65f-16e1928af360\map_icons_sprite_sheet_4x2_v2_1798176160703.jpg",
    [string]$OutDir = "d:\ProjectVNG\assets\ui\navigation",
    [string]$PreviewDir = "C:\Users\Ikari\.gemini\antigravity\brain\6fe82fc1-9623-443b-a65f-16e1928af360\scratch"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
New-Item -ItemType Directory -Force -Path $PreviewDir | Out-Null

$csCode = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class MapUiAssetProcessor
{
    private static bool IsMagenta(int r, int g, int b, int minRB, int maxG, int minDiff)
    {
        int rb = Math.Min(r, b);
        return rb >= minRB && g <= maxG && (rb - g) >= minDiff;
    }

    private static Bitmap StripMagentaAndCrop(string srcPath, out Rectangle opaqueBounds)
    {
        using (var raw = new Bitmap(srcPath))
        {
            var bmp = new Bitmap(raw.Width, raw.Height, PixelFormat.Format32bppArgb);
            using (var gr = Graphics.FromImage(bmp))
            {
                gr.DrawImage(raw, 0, 0, raw.Width, raw.Height);
            }

            int w = bmp.Width;
            int h = bmp.Height;
            var rect = new Rectangle(0, 0, w, h);
            var data = bmp.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
            int stride = Math.Abs(data.Stride);
            byte[] buf = new byte[stride * h];
            Marshal.Copy(data.Scan0, buf, 0, buf.Length);

            bool[] bg = new bool[w * h];
            var q = new Queue<int>();
            int[] dx4 = { 1, -1, 0, 0 };
            int[] dy4 = { 0, 0, 1, -1 };

            Action<int, int> seed = (x, y) =>
            {
                int idx = y * w + x;
                if (bg[idx]) return;
                int o = y * stride + x * 4;
                if (IsMagenta(buf[o + 2], buf[o + 1], buf[o], 140, 110, 60))
                {
                    bg[idx] = true;
                    q.Enqueue(idx);
                }
            };

            // Seed exterior border + center interior
            for (int x = 0; x < w; x++) { seed(x, 0); seed(x, h - 1); }
            for (int y = 0; y < h; y++) { seed(0, y); seed(w - 1, y); }
            for (int y = h / 3; y < (h * 2) / 3; y += 8)
                for (int x = w / 3; x < (w * 2) / 3; x += 8)
                    seed(x, y);

            while (q.Count > 0)
            {
                int cur = q.Dequeue();
                int x = cur % w;
                int y = cur / w;
                for (int k = 0; k < 4; k++)
                {
                    int nx = x + dx4[k];
                    int ny = y + dy4[k];
                    if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
                    int ni = ny * w + nx;
                    if (bg[ni]) continue;
                    int o = ny * stride + nx * 4;
                    if (IsMagenta(buf[o + 2], buf[o + 1], buf[o], 115, 130, 38))
                    {
                        bg[ni] = true;
                        q.Enqueue(ni);
                    }
                }
            }

            // Second pass: remove 1px magenta JPEG fringe & despill near background
            bool[] bg2 = (bool[])bg.Clone();
            for (int y = 1; y < h - 1; y++)
            {
                for (int x = 1; x < w - 1; x++)
                {
                    int idx = y * w + x;
                    if (bg[idx]) continue;
                    bool touchesBg = bg[idx - 1] || bg[idx + 1] || bg[idx - w] || bg[idx + w];
                    if (!touchesBg) continue;
                    int o = y * stride + x * 4;
                    int b = buf[o], g = buf[o + 1], r = buf[o + 2];
                    int minRB = Math.Min(r, b);
                    if (minRB - g >= 18 && g < 140)
                    {
                        // Magenta anti-alias halo pixel -> either clear if bright magenta or clamp dark outline
                        if (minRB > 105)
                        {
                            bg2[idx] = true;
                        }
                        else
                        {
                            // Despill to dark obsidian outline (#140f1e)
                            buf[o + 2] = (byte)Math.Min(r, 26);
                            buf[o + 1] = (byte)Math.Min(g, 20);
                            buf[o] = (byte)Math.Min(b, 34);
                        }
                    }
                }
            }

            // One more spill pass on remaining border pixels
            for (int y = 1; y < h - 1; y++)
            {
                for (int x = 1; x < w - 1; x++)
                {
                    int idx = y * w + x;
                    if (bg2[idx])
                    {
                        int o = y * stride + x * 4;
                        buf[o] = 0; buf[o + 1] = 0; buf[o + 2] = 0; buf[o + 3] = 0;
                        continue;
                    }
                    bool touchesBg = bg2[idx - 1] || bg2[idx + 1] || bg2[idx - w] || bg2[idx + w];
                    if (touchesBg)
                    {
                        int o = y * stride + x * 4;
                        int b = buf[o], g = buf[o + 1], r = buf[o + 2];
                        if (Math.Min(r, b) - g >= 22 && g < 110)
                        {
                            buf[o + 2] = (byte)Math.Min(r, 28);
                            buf[o + 1] = (byte)Math.Min(g, 22);
                            buf[o] = (byte)Math.Min(b, 36);
                        }
                    }
                }
            }
            for (int x = 0; x < w; x++)
            {
                if (bg2[x]) { int o = x * 4; buf[o]=0; buf[o+1]=0; buf[o+2]=0; buf[o+3]=0; }
                if (bg2[(h - 1) * w + x]) { int o = (h - 1) * stride + x * 4; buf[o]=0; buf[o+1]=0; buf[o+2]=0; buf[o+3]=0; }
            }
            for (int y = 0; y < h; y++)
            {
                if (bg2[y * w]) { int o = y * stride; buf[o]=0; buf[o+1]=0; buf[o+2]=0; buf[o+3]=0; }
                if (bg2[y * w + (w - 1)]) { int o = y * stride + (w - 1) * 4; buf[o]=0; buf[o+1]=0; buf[o+2]=0; buf[o+3]=0; }
            }

            int minX = w, minY = h, maxX = -1, maxY = -1;
            for (int y = 0; y < h; y++)
            {
                for (int x = 0; x < w; x++)
                {
                    if (buf[y * stride + x * 4 + 3] > 20)
                    {
                        if (x < minX) minX = x;
                        if (y < minY) minY = y;
                        if (x > maxX) maxX = x;
                        if (y > maxY) maxY = y;
                    }
                }
            }

            Marshal.Copy(buf, 0, data.Scan0, buf.Length);
            bmp.UnlockBits(data);

            opaqueBounds = new Rectangle(minX, minY, maxX - minX + 1, maxY - minY + 1);
            var cropped = new Bitmap(opaqueBounds.Width, opaqueBounds.Height, PixelFormat.Format32bppArgb);
            using (var gr = Graphics.FromImage(cropped))
            {
                gr.DrawImage(bmp, new Rectangle(0, 0, cropped.Width, cropped.Height), opaqueBounds, GraphicsUnit.Pixel);
            }
            bmp.Dispose();
            return cropped;
        }
    }

    private static Bitmap ResizeCrisp(Bitmap src, int dstW, int dstH)
    {
        var dst = new Bitmap(dstW, dstH, PixelFormat.Format32bppArgb);
        using (var gr = Graphics.FromImage(dst))
        {
            gr.InterpolationMode = InterpolationMode.HighQualityBicubic;
            gr.PixelOffsetMode = PixelOffsetMode.HighQuality;
            gr.CompositingQuality = CompositingQuality.HighQuality;
            gr.DrawImage(src, 0, 0, dstW, dstH);
        }
        // Harden alpha slightly so pixel edges stay crisp without fuzzy haze
        var rect = new Rectangle(0, 0, dstW, dstH);
        var data = dst.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
        int stride = Math.Abs(data.Stride);
        byte[] buf = new byte[stride * dstH];
        Marshal.Copy(data.Scan0, buf, 0, buf.Length);
        for (int i = 0; i < buf.Length; i += 4)
        {
            byte a = buf[i + 3];
            if (a < 48) { buf[i] = 0; buf[i + 1] = 0; buf[i + 2] = 0; buf[i + 3] = 0; }
            else if (a > 210) { buf[i + 3] = 255; }
        }
        Marshal.Copy(buf, 0, data.Scan0, buf.Length);
        dst.UnlockBits(data);
        return dst;
    }

    private static void SavePreview(Bitmap bmp, string previewPath)
    {
        int scale = Math.Max(1, 256 / Math.Max(bmp.Width, bmp.Height));
        int pw = bmp.Width * scale;
        int ph = bmp.Height * scale;
        using (var prev = new Bitmap(pw, ph, PixelFormat.Format32bppArgb))
        {
            using (var gr = Graphics.FromImage(prev))
            {
                int tile = 16;
                using (var b1 = new SolidBrush(Color.FromArgb(255, 22, 24, 34)))
                using (var b2 = new SolidBrush(Color.FromArgb(255, 34, 37, 50)))
                {
                    for (int y = 0; y < ph; y += tile)
                        for (int x = 0; x < pw; x += tile)
                            gr.FillRectangle((((x / tile) + (y / tile)) % 2 == 0) ? b1 : b2, x, y, tile, tile);
                }
                gr.InterpolationMode = InterpolationMode.NearestNeighbor;
                gr.PixelOffsetMode = PixelOffsetMode.Half;
                gr.DrawImage(bmp, 0, 0, pw, ph);
            }
            prev.Save(previewPath, ImageFormat.Png);
        }
    }

    public static void ProcessMinimapFrame(string srcPath, string dstFramePath, string dstCrestPath, string previewDir)
    {
        Rectangle bounds;
        using (var cropped = StripMagentaAndCrop(srcPath, out bounds))
        {
            int w = cropped.Width;
            int h = cropped.Height;

            // Extract top-center compass diamond crest (centered horizontally, top ~10% of frame)
            int crestHalfW = (int)(w * 0.042);
            int crestH = (int)(h * 0.095);
            int cx = w / 2;
            using (var crestRaw = new Bitmap(crestHalfW * 2, crestH, PixelFormat.Format32bppArgb))
            {
                using (var gr = Graphics.FromImage(crestRaw))
                {
                    gr.DrawImage(cropped, new Rectangle(0, 0, crestRaw.Width, crestRaw.Height),
                        new Rectangle(cx - crestHalfW, 0, crestHalfW * 2, crestH), GraphicsUnit.Pixel);
                }
                // Trim crest to tight opaque bounds and center into 24x24
                int minX = crestRaw.Width, minY = crestRaw.Height, maxX = -1, maxY = -1;
                for (int y = 0; y < crestRaw.Height; y++)
                    for (int x = 0; x < crestRaw.Width; x++)
                    {
                        Color p = crestRaw.GetPixel(x, y);
                        // Keep gold diamond pixels and dark outlines around diamond (skip side bar edges)
                        if (p.A > 40)
                        {
                            if (x < minX) minX = x;
                            if (y < minY) minY = y;
                            if (x > maxX) maxX = x;
                            if (y > maxY) maxY = y;
                        }
                    }
                using (var crestOut = ResizeCrisp(crestRaw, 24, 24))
                {
                    crestOut.Save(dstCrestPath, ImageFormat.Png);
                    SavePreview(crestOut, System.IO.Path.Combine(previewDir, "preview_minimap_crest.png"));
                }
            }

            // Patch top-center bar cleanly with straight bar section from left-of-center so 9-slice has zero stretch distortion!
            int patchHalf = (int)(w * 0.055);
            int barDepth = (int)(h * 0.11);
            int sampleX = (int)(w * 0.25);
            using (var gr = Graphics.FromImage(cropped))
            {
                gr.CompositingMode = CompositingMode.SourceCopy;
                gr.DrawImage(cropped,
                    new Rectangle(cx - patchHalf, 0, patchHalf * 2, barDepth),
                    new Rectangle(sampleX, 0, patchHalf * 2, barDepth),
                    GraphicsUnit.Pixel);
            }

            // Resize to crisp 128x128 for sleek 9-slice minimap border
            using (var finalFrame = ResizeCrisp(cropped, 128, 128))
            {
                finalFrame.Save(dstFramePath, ImageFormat.Png);
                SavePreview(finalFrame, System.IO.Path.Combine(previewDir, "preview_minimap_frame.png"));
            }
        }
    }

    public static void ProcessWorldmapFrame(string srcPath, string dstFramePath, string previewDir)
    {
        Rectangle bounds;
        using (var cropped = StripMagentaAndCrop(srcPath, out bounds))
        {
            int w = cropped.Width;
            int h = cropped.Height;

            // Smooth the center straight bars (copy the clean rivetless middle segment across the straight span between corners)
            // so 9-slice stretching never stretches side rivet bands!
            int corner = (int)(w * 0.22);
            int barT = (int)(w * 0.14);
            int midSpanStart = (int)(w * 0.36);
            int midSpanW = (int)(w * 0.28);

            using (var gr = Graphics.FromImage(cropped))
            {
                gr.CompositingMode = CompositingMode.SourceCopy;
                // Top & bottom straight bars
                gr.DrawImage(cropped, new Rectangle(corner, 0, w - corner * 2, barT),
                    new Rectangle(midSpanStart, 0, midSpanW, barT), GraphicsUnit.Pixel);
                gr.DrawImage(cropped, new Rectangle(corner, h - barT, w - corner * 2, barT),
                    new Rectangle(midSpanStart, h - barT, midSpanW, barT), GraphicsUnit.Pixel);
                // Left & right straight bars
                gr.DrawImage(cropped, new Rectangle(0, corner, barT, h - corner * 2),
                    new Rectangle(0, midSpanStart, barT, midSpanW), GraphicsUnit.Pixel);
                gr.DrawImage(cropped, new Rectangle(w - barT, corner, barT, h - corner * 2),
                    new Rectangle(w - barT, midSpanStart, barT, midSpanW), GraphicsUnit.Pixel);
            }

            using (var finalFrame = ResizeCrisp(cropped, 192, 192))
            {
                finalFrame.Save(dstFramePath, ImageFormat.Png);
                SavePreview(finalFrame, System.IO.Path.Combine(previewDir, "preview_worldmap_frame.png"));
            }
        }
    }

    public static void ProcessIconSheet4x2(string srcPath, string dstPath, string previewDir)
    {
        using (var raw = new Bitmap(srcPath))
        using (var work = new Bitmap(raw.Width, raw.Height, PixelFormat.Format32bppArgb))
        {
            using (var gr = Graphics.FromImage(work))
            {
                gr.DrawImage(raw, 0, 0, raw.Width, raw.Height);
            }

            int w = work.Width;
            int h = work.Height;
            var rect = new Rectangle(0, 0, w, h);
            var data = work.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
            int stride = Math.Abs(data.Stride);
            byte[] buf = new byte[stride * h];
            Marshal.Copy(data.Scan0, buf, 0, buf.Length);

            int cols = 4, rows = 2;
            int cellW = w / cols;
            int cellH = h / rows;
            int[] dx4 = { 1, -1, 0, 0 };
            int[] dy4 = { 0, 0, 1, -1 };

            var outSheet = new Bitmap(512, 256, PixelFormat.Format32bppArgb);
            using (var outG = Graphics.FromImage(outSheet))
            {
                outG.Clear(Color.Transparent);
                outG.InterpolationMode = InterpolationMode.HighQualityBicubic;
                outG.PixelOffsetMode = PixelOffsetMode.HighQuality;
                outG.CompositingQuality = CompositingQuality.HighQuality;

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

                        Action<int, int> seedW = (lx, ly) =>
                        {
                            int idx = ly * cw + lx;
                            if (bg[idx]) return;
                            int o = (y0 + ly) * stride + (x0 + lx) * 4;
                            int b = buf[o], g = buf[o + 1], rd = buf[o + 2];
                            int mn = Math.Min(rd, Math.Min(g, b));
                            int mx = Math.Max(rd, Math.Max(g, b));
                            if (mn >= 225 && (mx - mn) <= 22)
                            {
                                bg[idx] = true;
                                q.Enqueue(idx);
                            }
                        };

                        for (int lx = 0; lx < cw; lx++) { seedW(lx, 0); seedW(lx, ch - 1); }
                        for (int ly = 0; ly < ch; ly++) { seedW(0, ly); seedW(cw - 1, ly); }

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
                                int ni = ny * cw + nx;
                                if (bg[ni]) continue;
                                int o = (y0 + ny) * stride + (x0 + nx) * 4;
                                int b = buf[o], g = buf[o + 1], rd = buf[o + 2];
                                int mn = Math.Min(rd, Math.Min(g, b));
                                int mx = Math.Max(rd, Math.Max(g, b));
                                if (mn >= 212 && (mx - mn) <= 28)
                                {
                                    bg[ni] = true;
                                    q.Enqueue(ni);
                                }
                            }
                        }

                        // Remove 1px bright white halo touching background
                        bool[] bg2 = (bool[])bg.Clone();
                        for (int ly = 1; ly < ch - 1; ly++)
                        {
                            for (int lx = 1; lx < cw - 1; lx++)
                            {
                                int idx = ly * cw + lx;
                                if (bg[idx]) continue;
                                if (!(bg[idx - 1] || bg[idx + 1] || bg[idx - cw] || bg[idx + cw])) continue;
                                int o = (y0 + ly) * stride + (x0 + lx) * 4;
                                int b = buf[o], g = buf[o + 1], rd = buf[o + 2];
                                int mn = Math.Min(rd, Math.Min(g, b));
                                int mx = Math.Max(rd, Math.Max(g, b));
                                if (mn >= 170 && (mx - mn) <= 35)
                                {
                                    bg2[idx] = true;
                                }
                            }
                        }

                        int minX = cw, minY = ch, maxX = -1, maxY = -1;
                        var cellBmp = new Bitmap(cw, ch, PixelFormat.Format32bppArgb);
                        var cd = cellBmp.LockBits(new Rectangle(0, 0, cw, ch), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
                        int cStride = Math.Abs(cd.Stride);
                        byte[] cbuf = new byte[cStride * ch];

                        for (int ly = 0; ly < ch; ly++)
                        {
                            for (int lx = 0; lx < cw; lx++)
                            {
                                int idx = ly * cw + lx;
                                if (bg2[idx]) continue;
                                int srcO = (y0 + ly) * stride + (x0 + lx) * 4;
                                int dstO = ly * cStride + lx * 4;
                                cbuf[dstO] = buf[srcO];
                                cbuf[dstO + 1] = buf[srcO + 1];
                                cbuf[dstO + 2] = buf[srcO + 2];
                                cbuf[dstO + 3] = 255;
                                if (lx < minX) minX = lx;
                                if (ly < minY) minY = ly;
                                if (lx > maxX) maxX = lx;
                                if (ly > maxY) maxY = ly;
                            }
                        }
                        Marshal.Copy(cbuf, 0, cd.Scan0, cbuf.Length);
                        cellBmp.UnlockBits(cd);

                        if (maxX >= minX && maxY >= minY)
                        {
                            int bw = maxX - minX + 1;
                            int bh = maxY - minY + 1;
                            // Fit neatly into 112x112 inside each 128x128 cell (8px padding)
                            float scale = Math.Min(112.0f / bw, 112.0f / bh);
                            int dw = Math.Max(1, (int)Math.Round(bw * scale));
                            int dh = Math.Max(1, (int)Math.Round(bh * scale));
                            int dx = c * 128 + (128 - dw) / 2;
                            int dy = r * 128 + (128 - dh) / 2;
                            outG.DrawImage(cellBmp, new Rectangle(dx, dy, dw, dh), new Rectangle(minX, minY, bw, bh), GraphicsUnit.Pixel);
                        }
                        cellBmp.Dispose();
                    }
                }
            }

            work.UnlockBits(data);
            outSheet.Save(dstPath, ImageFormat.Png);
            SavePreview(outSheet, System.IO.Path.Combine(previewDir, "preview_map_markers_extra.png"));
            outSheet.Dispose();
        }
    }
}
"@

Add-Type -TypeDefinition $csCode -ReferencedAssemblies System.Drawing

Write-Host "Processing minimap frame..."
[MapUiAssetProcessor]::ProcessMinimapFrame($MinimapSrc, (Join-Path $OutDir "minimap_frame.png"), (Join-Path $OutDir "minimap_crest.png"), $PreviewDir)

Write-Host "Processing worldmap frame..."
[MapUiAssetProcessor]::ProcessWorldmapFrame($WorldmapSrc, (Join-Path $OutDir "worldmap_frame.png"), $PreviewDir)

Write-Host "Processing 4x2 map markers..."
[MapUiAssetProcessor]::ProcessIconSheet4x2($IconsSrc, (Join-Path $OutDir "map_markers_extra.png"), $PreviewDir)

Write-Host "Done! Outputs written to $OutDir"
