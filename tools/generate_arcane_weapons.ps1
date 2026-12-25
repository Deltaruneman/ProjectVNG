param()
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$outDir = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\assets\items\arcane_weapons_v1'))
New-Item -ItemType Directory -Path $outDir -Force | Out-Null

$code = @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;

public static class ArcaneWeaponArt {
    private const int G = 32;
    private const int Scale = 2; // 64x64 crisp pixel art

    private static Color Hex(string h) {
        if (h.StartsWith("#")) h = h.Substring(1);
        int a = 255;
        if (h.Length == 8) { a = Convert.ToInt32(h.Substring(0, 2), 16); h = h.Substring(2); }
        int r = Convert.ToInt32(h.Substring(0, 2), 16);
        int g = Convert.ToInt32(h.Substring(2, 2), 16);
        int b = Convert.ToInt32(h.Substring(4, 2), 16);
        return Color.FromArgb(a, r, g, b);
    }

    private static void P(Color[,] grid, int x, int y, string hex) {
        if (x < 0 || y < 0 || x >= G || y >= G) return;
        grid[x, y] = Hex(hex);
    }

    private static void Line(Color[,] grid, int x0, int y0, int x1, int y1, string hex) {
        int steps = Math.Max(Math.Abs(x1 - x0), Math.Abs(y1 - y0));
        for (int i = 0; i <= steps; i++) {
            float t = steps == 0 ? 0f : (float)i / steps;
            P(grid, (int)Math.Round(x0 + (x1 - x0) * t), (int)Math.Round(y0 + (y1 - y0) * t), hex);
        }
    }

    private static void Rect(Color[,] grid, int x, int y, int w, int h, string hex) {
        for (int yy = y; yy < y + h; yy++)
            for (int xx = x; xx < x + w; xx++)
                P(grid, xx, yy, hex);
    }

    private static void Circle(Color[,] grid, float cx, float cy, float r, string hex) {
        for (int y = 0; y < G; y++)
            for (int x = 0; x < G; x++) {
                float dx = x - cx, dy = y - cy;
                if (dx * dx + dy * dy <= r * r) P(grid, x, y, hex);
            }
    }

    private static void Ring(Color[,] grid, float cx, float cy, float rIn, float rOut, string hex) {
        for (int y = 0; y < G; y++)
            for (int x = 0; x < G; x++) {
                float d = (float)Math.Sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
                if (d >= rIn && d <= rOut) P(grid, x, y, hex);
            }
    }

    private static void AddOutline(Color[,] grid, string outlineHex) {
        Color[,] copy = (Color[,])grid.Clone();
        Color ol = Hex(outlineHex);
        int[] dx = { -1, 1, 0, 0 };
        int[] dy = { 0, 0, -1, 1 };
        for (int y = 1; y < G - 1; y++) {
            for (int x = 1; x < G - 1; x++) {
                if (copy[x, y].A != 0) continue;
                for (int k = 0; k < 4; k++) {
                    if (copy[x + dx[k], y + dy[k]].A > 200) {
                        grid[x, y] = ol;
                        break;
                    }
                }
            }
        }
    }

    private static void SaveGrid(Color[,] grid, string path) {
        using (var bmp = new Bitmap(G * Scale, G * Scale, PixelFormat.Format32bppArgb)) {
            for (int y = 0; y < G; y++) {
                for (int x = 0; x < G; x++) {
                    Color c = grid[x, y];
                    if (c.A == 0) continue;
                    for (int sy = 0; sy < Scale; sy++)
                        for (int sx = 0; sx < Scale; sx++)
                            bmp.SetPixel(x * Scale + sx, y * Scale + sy, c);
                }
            }
            bmp.Save(path, ImageFormat.Png);
        }
    }

    // All shaft weapons point NW (top-left tip, bottom-right handle) to match existing weapon atlas convention!
    public static void GenerateAll(string outDir) {
        GenerateWeapon(outDir, "starter_wand", 0);
        string[] ids = {
            "lightning_scepter", "lightning_lantern",
            "fire_staff", "fire_grimoire",
            "ice_prism", "ice_orb",
            "wind_wand", "wind_harp"
        };
        foreach (string id in ids) {
            for (int tier = 0; tier <= 2; tier++) {
                GenerateWeapon(outDir, id, tier);
            }
        }
    }

    private static void GenerateWeapon(string outDir, string id, int tier) {
        Color[,] g = new Color[G, G];

        if (id == "starter_wand") {
            Line(g, 25, 25, 11, 11, "#78350f");
            Line(g, 24, 25, 10, 11, "#b45309");
            Line(g, 25, 24, 11, 10, "#92400e");
            Rect(g, 24, 24, 3, 3, "#d97706");
            P(g, 25, 25, "#fde68a");
            P(g, 14, 14, "#facc15"); P(g, 13, 15, "#ca8a04"); P(g, 15, 13, "#ca8a04");
            Circle(g, 8.5f, 8.5f, 3.0f, "#3b82f6");
            Circle(g, 8.5f, 8.5f, 2.0f, "#93c5fd");
            P(g, 7, 7, "#ffffff"); P(g, 8, 8, "#ffffff");
            P(g, 5, 5, "#fef08a");
            AddOutline(g, "#1e1b2e");
        }
        else if (id == "lightning_scepter") {
            Line(g, 27, 27, 12, 12, "#2e1065");
            Line(g, 26, 27, 11, 12, "#6d28d9");
            Line(g, 27, 26, 12, 11, "#4c1d95");
            Rect(g, 25, 25, 3, 3, "#d97706"); P(g, 26, 26, "#fde047");
            P(g, 20, 20, "#facc15"); P(g, 19, 21, "#ca8a04"); P(g, 21, 19, "#ca8a04");
            P(g, 14, 14, "#facc15"); P(g, 13, 15, "#facc15"); P(g, 15, 13, "#facc15");
            // Sword-like lightning crown pointing NW
            Line(g, 11, 11, 5, 5, "#a855f7");
            Line(g, 10, 11, 4, 5, "#e879f9");
            Line(g, 11, 10, 5, 4, "#ffffff");
            // Crossguard
            Line(g, 15, 9, 9, 15, "#facc15");
            if (tier >= 1) {
                Line(g, 16, 8, 12, 4, "#fde047");
                Line(g, 8, 16, 4, 12, "#fde047");
                P(g, 4, 4, "#ffffff"); P(g, 3, 3, "#e879f9");
            }
            if (tier >= 2) {
                // Twin mini orbiting energy swords!
                Line(g, 21, 9, 16, 4, "#67e8f9"); P(g, 16, 4, "#ffffff"); P(g, 21, 9, "#facc15");
                Line(g, 9, 21, 4, 16, "#67e8f9"); P(g, 4, 16, "#ffffff"); P(g, 9, 21, "#facc15");
                P(g, 10, 3, "#fde047"); P(g, 3, 10, "#fde047");
            }
            AddOutline(g, "#160d2b");
        }
        else if (id == "lightning_lantern") {
            // Arcane floating lantern (centered upright)
            Line(g, 12, 4, 19, 4, "#ca8a04");
            Line(g, 16, 4, 16, 7, "#facc15");
            Rect(g, 10, 7, 12, 3, "#4c1d95");
            Rect(g, 11, 8, 10, 1, "#a855f7");
            Rect(g, 9, 10, 14, 12, "#312e81");
            Rect(g, 11, 11, 10, 10, "#7c3aed");
            Rect(g, 13, 12, 6, 8, "#e879f9");
            Rect(g, 14, 13, 4, 6, "#fef08a");
            Rect(g, 15, 14, 2, 4, "#ffffff");
            // Cage bars
            Line(g, 16, 10, 16, 22, "#4c1d95");
            Rect(g, 10, 22, 12, 3, "#ca8a04");
            Rect(g, 12, 23, 8, 1, "#fde047");
            Line(g, 16, 25, 16, 28, "#a855f7"); P(g, 16, 28, "#facc15");
            if (tier >= 1) {
                Line(g, 6, 14, 8, 16, "#facc15"); P(g, 5, 13, "#ffffff");
                Line(g, 25, 14, 23, 16, "#facc15"); P(g, 26, 13, "#ffffff");
                P(g, 16, 2, "#ffffff");
            }
            if (tier >= 2) {
                Line(g, 5, 9, 8, 12, "#67e8f9"); Line(g, 26, 9, 23, 12, "#67e8f9");
                Line(g, 6, 22, 9, 19, "#e879f9"); Line(g, 25, 22, 22, 19, "#e879f9");
                Circle(g, 16f, 16f, 2.2f, "#ffffff");
            }
            AddOutline(g, "#160d2b");
        }
        else if (id == "fire_staff") {
            Line(g, 27, 27, 13, 13, "#292524");
            Line(g, 26, 27, 12, 13, "#57534e");
            Line(g, 27, 26, 13, 12, "#7c2d12");
            Rect(g, 25, 25, 3, 3, "#ea580c"); P(g, 26, 26, "#fb923c");
            // Volcanic cradle horns around magma orb
            Line(g, 13, 13, 16, 8, "#9a3412"); Line(g, 16, 8, 13, 4, "#f59e0b");
            Line(g, 13, 13, 8, 16, "#9a3412"); Line(g, 8, 16, 4, 13, "#f59e0b");
            Circle(g, 9.0f, 9.0f, 3.6f, "#dc2626");
            Circle(g, 9.0f, 9.0f, 2.6f, "#f97316");
            Circle(g, 8.5f, 8.5f, 1.5f, "#fef08a");
            P(g, 8, 8, "#ffffff");
            if (tier >= 1) {
                Line(g, 16, 8, 15, 3, "#fde047");
                Line(g, 8, 16, 3, 15, "#fde047");
                Circle(g, 8.5f, 8.5f, 2.0f, "#fde047");
                P(g, 5, 5, "#fb923c"); P(g, 4, 4, "#ef4444");
            }
            if (tier >= 2) {
                Ring(g, 9.0f, 9.0f, 5.2f, 6.2f, "#f97316");
                P(g, 4, 4, "#fef08a"); P(g, 14, 3, "#ffffff"); P(g, 3, 14, "#ffffff");
                Circle(g, 9.0f, 9.0f, 2.2f, "#ffffff");
            }
            AddOutline(g, "#230c07");
        }
        else if (id == "fire_grimoire") {
            // Open floating spellbook (centered)
            Rect(g, 4, 10, 24, 16, "#7f1d1d");
            Rect(g, 5, 11, 10, 14, "#fef3c7");
            Rect(g, 17, 11, 10, 14, "#fde68a");
            Rect(g, 15, 10, 2, 16, "#92400e");
            // Gold clasps
            Rect(g, 4, 10, 2, 2, "#facc15"); Rect(g, 26, 10, 2, 2, "#facc15");
            Rect(g, 4, 24, 2, 2, "#facc15"); Rect(g, 26, 24, 2, 2, "#facc15");
            // Glowing runes on pages
            Line(g, 7, 14, 12, 14, "#ef4444"); Line(g, 8, 17, 12, 17, "#f97316"); Line(g, 7, 20, 11, 20, "#ef4444");
            Line(g, 19, 14, 24, 14, "#ef4444"); Line(g, 19, 17, 23, 17, "#f97316"); Line(g, 20, 20, 24, 20, "#ef4444");
            if (tier >= 1) {
                Circle(g, 16f, 6.5f, 3.0f, "#f97316");
                Circle(g, 16f, 6.5f, 1.8f, "#fef08a");
                P(g, 16, 6, "#ffffff");
            }
            if (tier >= 2) {
                Circle(g, 8f, 6f, 1.6f, "#fb923c"); P(g, 8, 6, "#fef08a");
                Circle(g, 24f, 6f, 1.6f, "#fb923c"); P(g, 24, 6, "#fef08a");
                P(g, 16, 2, "#ffffff");
            }
            AddOutline(g, "#230c07");
        }
        else if (id == "ice_prism") {
            Line(g, 27, 27, 13, 13, "#334155");
            Line(g, 26, 27, 12, 13, "#94a3b8");
            Line(g, 27, 26, 13, 12, "#cbd5e1");
            Rect(g, 25, 25, 3, 3, "#0284c7"); P(g, 26, 26, "#bae6fd");
            // Silver prism diamond frame
            Line(g, 13, 13, 16, 7, "#e2e8f0"); Line(g, 16, 7, 9, 3, "#cbd5e1");
            Line(g, 13, 13, 7, 16, "#e2e8f0"); Line(g, 7, 16, 3, 9, "#cbd5e1");
            // Levitating cyan crystal core
            Circle(g, 9.0f, 9.0f, 3.0f, "#0284c7");
            Circle(g, 9.0f, 9.0f, 2.0f, "#38bdf8");
            P(g, 8, 8, "#ffffff"); P(g, 9, 9, "#e0f2fe");
            if (tier >= 1) {
                Line(g, 9, 3, 4, 4, "#7dd3fc"); Line(g, 3, 9, 4, 4, "#7dd3fc");
                P(g, 4, 4, "#ffffff"); P(g, 16, 7, "#7dd3fc"); P(g, 7, 16, "#7dd3fc");
            }
            if (tier >= 2) {
                Ring(g, 9.0f, 9.0f, 5.5f, 6.4f, "#7dd3fc");
                P(g, 9, 2, "#ffffff"); P(g, 2, 9, "#ffffff");
                Circle(g, 9.0f, 9.0f, 2.2f, "#ffffff");
            }
            AddOutline(g, "#0c1e33");
        }
        else if (id == "ice_orb") {
            // Astrolabe Crystal Orb (centered)
            Ring(g, 16f, 16f, 9.5f, 11.0f, "#94a3b8");
            Ring(g, 16f, 16f, 9.5f, 10.3f, "#e2e8f0");
            Circle(g, 16f, 16f, 6.2f, "#0369a1");
            Circle(g, 16f, 16f, 4.8f, "#38bdf8");
            Circle(g, 14.5f, 14.5f, 2.4f, "#bae6fd");
            P(g, 14, 14, "#ffffff"); P(g, 15, 14, "#ffffff");
            if (tier >= 1) {
                Line(g, 7, 24, 24, 7, "#e2e8f0");
                P(g, 16, 5, "#7dd3fc"); P(g, 16, 27, "#7dd3fc");
            }
            if (tier >= 2) {
                Circle(g, 16f, 3.5f, 1.8f, "#bae6fd"); P(g, 16, 3, "#ffffff");
                Circle(g, 16f, 28.5f, 1.8f, "#bae6fd");
                Circle(g, 3.5f, 16f, 1.8f, "#bae6fd"); P(g, 3, 16, "#ffffff");
                Circle(g, 28.5f, 16f, 1.8f, "#bae6fd");
            }
            AddOutline(g, "#0c1e33");
        }
        else if (id == "wind_wand") {
            Line(g, 26, 26, 13, 13, "#065f46");
            Line(g, 25, 26, 12, 13, "#10b981");
            Line(g, 26, 25, 13, 12, "#d1fae5");
            Rect(g, 24, 24, 3, 3, "#34d399"); P(g, 25, 25, "#fef9c3");
            // Crescent moon chakram head
            Ring(g, 9.5f, 9.5f, 3.8f, 5.4f, "#10b981");
            Ring(g, 9.0f, 9.0f, 3.8f, 4.8f, "#6ee7b7");
            Circle(g, 9.5f, 9.5f, 1.8f, "#fef08a"); P(g, 9, 9, "#ffffff");
            if (tier >= 1) {
                Line(g, 16, 16, 20, 14, "#6ee7b7");
                Line(g, 16, 16, 14, 20, "#34d399");
                P(g, 4, 8, "#ffffff"); P(g, 8, 4, "#ffffff");
            }
            if (tier >= 2) {
                Ring(g, 9.5f, 9.5f, 6.6f, 7.4f, "#a7f3d0");
                P(g, 3, 3, "#fef08a"); P(g, 15, 4, "#ffffff"); P(g, 4, 15, "#ffffff");
            }
            AddOutline(g, "#06261c");
        }
        else if (id == "wind_harp") {
            // Spirit Harp (centered)
            Rect(g, 8, 6, 3, 20, "#059669");
            Rect(g, 9, 6, 1, 20, "#6ee7b7");
            Line(g, 8, 25, 23, 21, "#047857");
            Line(g, 9, 24, 22, 20, "#34d399");
            Line(g, 8, 6, 17, 6, "#fef08a");
            Line(g, 17, 6, 23, 11, "#34d399");
            Line(g, 23, 11, 23, 21, "#10b981");
            // Glowing strings
            Line(g, 13, 7, 13, 23, "#d1fae5");
            Line(g, 16, 7, 16, 22, "#fef08a");
            Line(g, 19, 8, 19, 21, "#d1fae5");
            if (tier >= 1) {
                Line(g, 5, 11, 7, 13, "#6ee7b7"); P(g, 4, 10, "#ffffff");
                Line(g, 25, 9, 27, 7, "#fef08a"); P(g, 27, 7, "#ffffff");
            }
            if (tier >= 2) {
                Circle(g, 16f, 14f, 2.2f, "#ffffff");
                P(g, 5, 19, "#6ee7b7"); P(g, 26, 16, "#fef08a"); P(g, 16, 3, "#ffffff");
            }
            AddOutline(g, "#06261c");
        }

        string fileName = (id == "starter_wand")
            ? "starter_wand.png"
            : string.Format("{0}_t{1}.png", id, tier);
        SaveGrid(g, Path.Combine(outDir, fileName));
    }
}
'@

Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing
[ArcaneWeaponArt]::GenerateAll($outDir)
$files = Get-ChildItem -Path $outDir -Filter '*.png'
Write-Output ("Generated {0} arcane weapon sprites in {1}" -f $files.Count, $outDir)
