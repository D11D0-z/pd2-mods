// Generator for Weapon Skins Everywhere melee assets.
// Reads the game's asset crates, and for every melee unit:
//   * writes a "<materials>_wse_cc.material_config" that uses the weapon-skin shader (generic_customizable)
//   * if the melee model has no second UV channel (the skin shader needs TEXCOORD1), writes a patched
//     copy of the .model with UV1 duplicated into UV2 (overrides the vanilla model via supermod.xml)
// Run through tools/generate.ps1. Needs only .NET Framework (no Python/Node on the target machine).
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Text;
using System.Xml;

public static class MeleeSkinGen
{
    // ---------------------------------------------------------------- hashing (Bob Jenkins lookup8, level 0)
    static void Mix(ref ulong a, ref ulong b, ref ulong c)
    {
        a -= b; a -= c; a ^= (c >> 43); b -= c; b -= a; b ^= (a << 9); c -= a; c -= b; c ^= (b >> 8);
        a -= b; a -= c; a ^= (c >> 38); b -= c; b -= a; b ^= (a << 23); c -= a; c -= b; c ^= (b >> 5);
        a -= b; a -= c; a ^= (c >> 35); b -= c; b -= a; b ^= (a << 49); c -= a; c -= b; c ^= (b >> 11);
        a -= b; a -= c; a ^= (c >> 12); b -= c; b -= a; b ^= (a << 18); c -= a; c -= b; c ^= (b >> 22);
    }

    public static ulong Hash(string s)
    {
        byte[] k = Encoding.ASCII.GetBytes(s);
        int len = k.Length; ulong a = 0, b = 0, c = 0x9e3779b97f4a7c13UL; int i = 0;
        while (len >= 24)
        {
            a += BitConverter.ToUInt64(k, i); b += BitConverter.ToUInt64(k, i + 8); c += BitConverter.ToUInt64(k, i + 16);
            Mix(ref a, ref b, ref c); i += 24; len -= 24;
        }
        c += (ulong)k.Length;
        for (int j = len - 1; j >= 0; j--)
        {
            ulong v = k[i + j];
            if (j >= 16) c += v << (8 * (j - 15)); else if (j >= 8) b += v << (8 * (j - 8)); else a += v << (8 * j);
        }
        Mix(ref a, ref b, ref c);
        return c;
    }

    // ---------------------------------------------------------------- crates
    struct Entry { public ulong off, unp, pack; public string file; }
    static Dictionary<string, Entry> _index;

    static void BuildIndex(string assetsDir)
    {
        _index = new Dictionary<string, Entry>();
        foreach (var f in Directory.GetFiles(assetsDir, "*.crate"))
        {
            using (var br = new BinaryReader(File.OpenRead(f)))
            {
                br.ReadUInt32(); br.ReadUInt32(); ulong n = br.ReadUInt64();
                for (ulong i = 0; i < n; i++)
                {
                    ulong type = br.ReadUInt64(), name = br.ReadUInt64();
                    var e = new Entry { off = br.ReadUInt64(), unp = br.ReadUInt64(), pack = br.ReadUInt64(), file = f };
                    br.ReadUInt64();
                    _index[type + "|" + name] = e;
                }
            }
        }
    }

    static byte[] Get(string type, string name)
    {
        Entry e;
        if (!_index.TryGetValue(Hash(type) + "|" + Hash(name), out e)) return null;
        using (var fs = File.OpenRead(e.file))
        {
            fs.Seek((long)e.off, SeekOrigin.Begin);
            var buf = new byte[e.pack]; int r = 0;
            while (r < buf.Length) { int x = fs.Read(buf, r, buf.Length - r); if (x <= 0) break; r += x; }
            if (e.pack == e.unp) return buf;
            using (var ms = new MemoryStream(buf, 2, buf.Length - 2))
            using (var ds = new DeflateStream(ms, CompressionMode.Decompress))
            using (var o = new MemoryStream()) { ds.CopyTo(o); return o.ToArray(); }
        }
    }

    // ---------------------------------------------------------------- model patch (add UV2 = copy of UV1)
    const uint GEOMETRY = 0x7AB072D3;
    const uint TEX0 = 7, TEX1 = 8;

    static int FormatBytes(uint fmt)
    {
        switch (fmt) { case 1: return 4; case 2: return 8; case 3: return 12; case 4: return 16; case 5: return 4; case 7: return 8; case 8: return 4; case 9: return 4; default: return -1; }
    }

    // Returns patched bytes, or null if no geometry needed a patch. Throws on layouts it does not understand.
    public static byte[] PatchModel(byte[] src, out int patchedGeos)
    {
        patchedGeos = 0;
        var br = new BinaryReader(new MemoryStream(src));
        var outMs = new MemoryStream(); var bw = new BinaryWriter(outMs);
        int count = br.ReadInt32(); bool dodb = false; uint dodbVer = 0;
        if ((uint)count == 0x42444f44u) { dodb = true; dodbVer = br.ReadUInt32(); br.ReadUInt32(); count = br.ReadInt32(); }
        else if (count == -1) throw new Exception("old (-1) model header not supported");

        var sections = new List<byte[]>();
        for (int s = 0; s < count; s++)
        {
            uint type = br.ReadUInt32(); uint id = br.ReadUInt32(); uint size = br.ReadUInt32();
            byte[] data = br.ReadBytes((int)size);
            if (type == GEOMETRY)
            {
                byte[] nd = PatchGeometry(data);
                if (nd != null) { data = nd; patchedGeos++; }
            }
            var sm = new MemoryStream(); var sw = new BinaryWriter(sm);
            sw.Write(type); sw.Write(id); sw.Write((uint)data.Length); sw.Write(data);
            sections.Add(sm.ToArray());
        }
        byte[] rest = br.ReadBytes((int)(src.Length - br.BaseStream.Position));
        if (patchedGeos == 0) return null;

        long total = 0; foreach (var s in sections) total += s.Length;
        if (dodb) { bw.Write(0x42444f44u); bw.Write(dodbVer); bw.Write((uint)(16 + total + rest.Length)); bw.Write(count); }
        else bw.Write(count);
        foreach (var s in sections) bw.Write(s);
        bw.Write(rest);
        return outMs.ToArray();
    }

    static byte[] PatchGeometry(byte[] d)
    {
        var br = new BinaryReader(new MemoryStream(d));
        uint vc = br.ReadUInt32(); uint hc = br.ReadUInt32();
        var fmts = new uint[hc]; var types = new uint[hc];
        for (int h = 0; h < hc; h++) { fmts[h] = br.ReadUInt32(); types[h] = br.ReadUInt32(); }
        int uv0 = -1; bool hasUv1 = false; long dataLen = 0;
        for (int h = 0; h < hc; h++)
        {
            int fb = FormatBytes(fmts[h]);
            if (fb < 0) throw new Exception("unknown vertex format " + fmts[h]);
            dataLen += (long)fb * vc;
            if (types[h] == TEX0) uv0 = h;
            if (types[h] == TEX1) hasUv1 = true;
        }
        long hdr = 8 + 8L * hc;
        if (hdr + dataLen + 8 != d.Length) throw new Exception("geometry size mismatch (" + (hdr + dataLen + 8) + " vs " + d.Length + ")");
        if (hasUv1 || uv0 < 0) return null;

        var o = new MemoryStream(); var w = new BinaryWriter(o);
        w.Write(vc); w.Write(hc + 1);
        for (int h = 0; h < hc; h++)
        {
            w.Write(fmts[h]); w.Write(types[h]);
            if (h == uv0) { w.Write(fmts[h]); w.Write(TEX1); }
        }
        long pos = hdr;
        for (int h = 0; h < hc; h++)
        {
            int len = FormatBytes(fmts[h]) * (int)vc;
            w.Write(d, (int)pos, len);
            if (h == uv0) w.Write(d, (int)pos, len);
            pos += len;
        }
        w.Write(d, (int)pos, d.Length - (int)pos); // trailing hash
        return o.ToArray();
    }

    // ---------------------------------------------------------------- skin-mask diffuse ("_df_cc") from a normal diffuse
    // Weapon _df_cc textures are packed masks, not colour images. Measured in game by putting uniform
    // test textures on a melee with the skin shader (2026-11-14):
    //   R = darkening / secondary mask (255 -> black paint; must be 0)
    //   G = brightness the skin colour follows (128 -> full colour, 255 -> brighter)
    //   B = no visible effect
    //   A = unpainted mask (the melee's own alpha left the knife bare silver; 0 -> fully painted)
    // A melee _df is a colour image (its alpha is spec/gloss), so: rewrite each DXT colour block's two
    // endpoints to (R 0, G = 100 + luminance * 0.6, B full) and keep the indices (interpolation is
    // linear, so every texel keeps its own shading), and clear the alpha block.
    static ushort ToMask565(ushort c)
    {
        int r = (c >> 11) * 255 / 31, g = ((c >> 5) & 63) * 255 / 63, b = (c & 31) * 255 / 31;
        double lum = 0.299 * r + 0.587 * g + 0.114 * b;
        int gg = (int)Math.Round(100 + lum * (253 - 100) / 255.0);
        return (ushort)(((gg * 63 / 255) << 5) | 31);
    }

    // DXT1 has no alpha channel (reads as opaque = unpainted), so DXT1 sources are rewritten as DXT5
    // with a zero alpha block in front of each colour block.
    static byte[] Dxt1ToDxt5(byte[] src)
    {
        int blocks = (src.Length - 128) / 8;
        var dst = new byte[128 + blocks * 16];
        Array.Copy(src, dst, 128);
        Encoding.ASCII.GetBytes("DXT5").CopyTo(dst, 84);
        uint linear = BitConverter.ToUInt32(src, 20);
        BitConverter.GetBytes(linear * 2).CopyTo(dst, 20);
        for (int i = 0; i < blocks; i++)
        {
            int s = 128 + i * 8, d = 128 + i * 16;
            ushort c0 = BitConverter.ToUInt16(src, s), c1 = BitConverter.ToUInt16(src, s + 2);
            uint idx = BitConverter.ToUInt32(src, s + 4);
            if (c0 <= c1)
            {
                // 3-colour block: DXT5 always decodes 4-colour; map idx 3 (transparent black) to the nearer endpoint
                uint r = 0;
                for (int k = 0; k < 16; k++)
                {
                    uint v = (idx >> (2 * k)) & 3;
                    if (v == 3) v = 0;
                    else if (v == 2) v = 2; // midpoint stays an interpolant (1/3 vs 1/2: close enough)
                    r |= v << (2 * k);
                }
                idx = r;
            }
            BitConverter.GetBytes(c0).CopyTo(dst, d + 8);
            BitConverter.GetBytes(c1).CopyTo(dst, d + 10);
            BitConverter.GetBytes(idx).CopyTo(dst, d + 12);
        }
        return dst;
    }

    public static byte[] MakeCcTexture(byte[] src)
    {
        if (src.Length < 128 || Encoding.ASCII.GetString(src, 0, 4) != "DDS ") return null;
        string four = Encoding.ASCII.GetString(src, 84, 4);
        if (four == "DXT1") { src = Dxt1ToDxt5(src); four = "DXT5"; }
        int blockSize, colorOffset;
        if (four == "DXT5" || four == "DXT4" || four == "DXT3") { blockSize = 16; colorOffset = 8; }
        else return null;
        var dst = (byte[])src.Clone();
        for (int o = 128; o + 16 <= dst.Length; o += 16)
        {
            if (four == "DXT3") { for (int k = 0; k < 8; k++) dst[o + k] = 0; }
            else { dst[o] = 0; dst[o + 1] = 0; for (int k = 2; k < 8; k++) dst[o + k] = 0; } // alpha 0 everywhere
        }
        for (int o = 128; o + blockSize <= dst.Length; o += blockSize)
        {
            int p = o + colorOffset;
            ushort c0 = BitConverter.ToUInt16(dst, p), c1 = BitConverter.ToUInt16(dst, p + 2);
            ushort n0 = ToMask565(c0), n1 = ToMask565(c1);
            uint idx = BitConverter.ToUInt32(dst, p + 4);
            if (blockSize == 8)
            {
                // DXT1: c0 > c1 selects 4-colour mode, c0 <= c1 3-colour + transparent; keep the mode
                bool four_mode = c0 > c1;
                if (four_mode && n0 <= n1)
                {
                    if (n0 == n1) { if (n1 > 0) n1--; else n0++; }
                    else { ushort t = n0; n0 = n1; n1 = t; idx = SwapIdx(idx, true); }
                }
                else if (!four_mode && n0 > n1) { ushort t = n0; n0 = n1; n1 = t; idx = SwapIdx(idx, false); }
            }
            BitConverter.GetBytes(n0).CopyTo(dst, p);
            BitConverter.GetBytes(n1).CopyTo(dst, p + 2);
            BitConverter.GetBytes(idx).CopyTo(dst, p + 4);
        }
        return dst;
    }

    // endpoints swapped: 0<->1, and in 4-colour mode 2<->3 (the two interpolants)
    static uint SwapIdx(uint idx, bool fourMode)
    {
        uint r = 0;
        for (int i = 0; i < 16; i++)
        {
            uint v = (idx >> (2 * i)) & 3;
            if (v == 0) v = 1; else if (v == 1) v = 0; else if (fourMode) v = v == 2 ? 3u : 2u;
            r |= v << (2 * i);
        }
        return r;
    }

    // ---------------------------------------------------------------- material config transform
    const string CC = "generic_customizable:CUBE_ENVIRONMENT_MAPPING:DECAL_STICKER_UV2:DEPTH_SCALING:DIFFUSE_TEXTURE:GRADIENTMAP:NORMALMAP:PATTERN_GRADIENTMAP:PATTERN_GRADIENTMAP_ANGLE_OFFSET:PATTERN_UV2:WEAR_TEAR_MASKING";
    const string CC_NODEPTH = "generic_customizable:CUBE_ENVIRONMENT_MAPPING:DECAL_STICKER_UV2:DIFFUSE_TEXTURE:GRADIENTMAP:NORMALMAP:PATTERN_GRADIENTMAP:PATTERN_GRADIENTMAP_ANGLE_OFFSET:PATTERN_UV2:WEAR_TEAR_MASKING";
    const string CC_SKINNED = "generic_customizable:CUBE_ENVIRONMENT_MAPPING:DECAL_STICKER_UV2:DEPTH_SCALING:DIFFUSE_TEXTURE:GRADIENTMAP:NORMALMAP:PATTERN_GRADIENTMAP:PATTERN_GRADIENTMAP_ANGLE_OFFSET:PATTERN_UV2:SKINNED_3WEIGHTS:WEAR_TEAR_MASKING";
    const string CC_SKINNED_NODEPTH = "generic_customizable:CUBE_ENVIRONMENT_MAPPING:DECAL_STICKER_UV2:DIFFUSE_TEXTURE:GRADIENTMAP:NORMALMAP:PATTERN_GRADIENTMAP:PATTERN_GRADIENTMAP_ANGLE_OFFSET:PATTERN_UV2:SKINNED_3WEIGHTS:WEAR_TEAR_MASKING";
    static readonly string[] BLOCKING = { "SELF_ILLUMINATION", "DIFFUSE_UVANIM", "VERTEX_COLOR", "OPACITY", "ALPHA", "VERTEX_ALPHA" };

    static string CcTemplate(string rt)
    {
        if (!rt.StartsWith("generic:")) return null;
        var defs = new HashSet<string>(rt.Substring(8).Split(':'));
        if (!defs.Contains("DIFFUSE_TEXTURE") || !defs.Contains("NORMALMAP")) return null;
        foreach (var b in BLOCKING) if (defs.Contains(b)) return null;
        bool depth = defs.Contains("DEPTH_SCALING"), skinned = defs.Contains("SKINNED_3WEIGHTS");
        return skinned ? (depth ? CC_SKINNED : CC_SKINNED_NODEPTH) : (depth ? CC : CC_NODEPTH);
    }

    static void AddTex(XmlDocument doc, XmlElement m, string tag, string file)
    {
        var e = doc.CreateElement(tag); e.SetAttribute("file", file); m.AppendChild(e);
    }

    static void AddVar(XmlDocument doc, XmlElement m, string name, string type, string value)
    {
        var e = doc.CreateElement("variable"); e.SetAttribute("value", value); e.SetAttribute("type", type); e.SetAttribute("name", name); m.AppendChild(e);
    }

    // Returns new XML or null when no material could be converted.
    public static string TransformMaterialConfig(string xml, out int converted)
    {
        converted = 0;
        var doc = new XmlDocument(); doc.PreserveWhitespace = false; doc.LoadXml(xml);
        foreach (XmlNode node in doc.DocumentElement.ChildNodes)
        {
            var m = node as XmlElement; if (m == null || m.Name != "material") continue;
            string cc = CcTemplate(m.GetAttribute("render_template"));
            if (cc == null) continue;
            string diffuse = null, normal = null;
            var keepVars = new List<XmlElement>();
            foreach (XmlNode c in m.ChildNodes)
            {
                var ce = c as XmlElement; if (ce == null) continue;
                if (ce.Name == "diffuse_texture") diffuse = ce.GetAttribute("file");
                else if (ce.Name == "bump_normal_texture") normal = ce.GetAttribute("file");
            }
            if (diffuse == null || normal == null || diffuse == "" || normal == "") continue;
            string matName = m.GetAttribute("name");
            m.RemoveAll(); // drops children and attributes
            m.SetAttribute("name", matName);
            m.SetAttribute("render_template", cc);
            m.SetAttribute("unique", "true");
            m.SetAttribute("version", "2");
            AddTex(doc, m, "diffuse_texture", diffuse);
            AddTex(doc, m, "bump_normal_texture", normal);
            AddTex(doc, m, "diffuse_layer1_texture", "units/payday2_cash/safes/default/base_gradient/base_default_df");
            AddTex(doc, m, "diffuse_layer2_texture", "units/payday2_cash/safes/default/pattern_gradient/gradient_default_df");
            AddTex(doc, m, "diffuse_layer0_texture", "units/payday2_cash/safes/default/pattern/pattern_default_df");
            AddTex(doc, m, "diffuse_layer3_texture", "units/payday2_cash/safes/default/sticker/sticker_default_df");
            var refl = doc.CreateElement("reflection_texture"); refl.SetAttribute("type", "cube"); refl.SetAttribute("global_texture", "current_global_texture"); m.AppendChild(refl);
            AddVar(doc, m, "pattern_tweak", "vector3", "1 0 1");
            AddVar(doc, m, "pattern_pos", "vector3", "0 0 0");
            AddVar(doc, m, "wear_tear_value", "scalar", "1");
            AddVar(doc, m, "uv_scale", "vector3", "1 1 1");
            AddVar(doc, m, "uv_offset_rot", "vector3", "0 0 0");
            AddVar(doc, m, "cubemap_pattern_control", "vector3", "0 0 0");
            converted++;
        }
        if (converted == 0) return null;
        var sb = new StringBuilder();
        var settings = new XmlWriterSettings { Indent = true, IndentChars = "\t", OmitXmlDeclaration = true, Encoding = new UTF8Encoding(false) };
        using (var w = XmlWriter.Create(sb, settings)) doc.Save(w);
        return sb.ToString();
    }

    static string Attr(string xml, string tag, string attr)
    {
        // Regex, not XmlDocument: Diesel accepts malformed unit/object XML (e.g. arena melees)
        var m = System.Text.RegularExpressions.Regex.Match(xml, "<" + tag + "\\b[^>]*?\\b" + attr + "\\s*=\\s*\"([^\"]*)\"");
        return m.Success && m.Groups[1].Value != "" ? m.Groups[1].Value : null;
    }

    // ---------------------------------------------------------------- main
    public static int Run(string assetsDir, string modDir, string[] unitPaths, TextWriter log)
    {
        log.WriteLine("Indexing crates in " + assetsDir + " ...");
        BuildIndex(assetsDir);
        log.WriteLine("  " + _index.Count + " entries");

        string outAssets = Path.Combine(modDir, "assets");
        if (Directory.Exists(outAssets)) Directory.Delete(outAssets, true);
        Directory.CreateDirectory(outAssets);

        var assetNames = new List<string>();
        var ccmap = new SortedDictionary<string, string>();
        var seenMat = new HashSet<string>(); var seenModel = new HashSet<string>();
        var seenTex = new Dictionary<string, bool>();
        int okUnits = 0;

        foreach (var unitPathRaw in unitPaths)
        {
            string unitPath = unitPathRaw.Trim();
            if (unitPath == "" || unitPath.StartsWith("#")) continue;
            try
            {
                byte[] unit = Get("unit", unitPath);
                if (unit == null) { log.WriteLine("MISS unit " + unitPath); continue; }
                string objPath = Attr(Encoding.UTF8.GetString(unit), "object", "file");
                byte[] obj = objPath == null ? null : Get("object", objPath);
                if (obj == null) { log.WriteLine("MISS object for " + unitPath); continue; }
                string matPath = Attr(Encoding.UTF8.GetString(obj), "diesel", "materials") ?? objPath;
                byte[] mat = Get("material_config", matPath);
                if (mat == null) { log.WriteLine("MISS material_config " + matPath); continue; }

                string ccPath = matPath + "_wse_cc";
                if (!seenMat.Contains(matPath))
                {
                    int conv;
                    string ccXml = TransformMaterialConfig(Encoding.UTF8.GetString(mat).TrimStart('﻿'), out conv);
                    if (ccXml == null) { log.WriteLine("SKIP no convertible material: " + unitPath); continue; }
                    // point each converted material at a skin-mask version of its diffuse texture
                    ccXml = System.Text.RegularExpressions.Regex.Replace(ccXml, "<diffuse_texture file=\"([^\"]+)\"", m =>
                    {
                        string df = m.Groups[1].Value;
                        string dfcc = df + "_wse_cc";
                        if (!seenTex.ContainsKey(df))
                        {
                            byte[] tex = Get("texture", df);
                            byte[] cc = tex == null ? null : MakeCcTexture(tex);
                            seenTex[df] = cc != null;
                            if (cc != null)
                            {
                                string tf = Path.Combine(outAssets, dfcc.Replace('/', Path.DirectorySeparatorChar) + ".texture");
                                Directory.CreateDirectory(Path.GetDirectoryName(tf));
                                File.WriteAllBytes(tf, cc);
                                assetNames.Insert(0, dfcc + ".texture"); // textures before material configs
                            }
                            else log.WriteLine("keep original diffuse (unsupported format) " + df);
                        }
                        return "<diffuse_texture file=\"" + (seenTex[df] ? dfcc : df) + "\"";
                    });
                    string f = Path.Combine(outAssets, ccPath.Replace('/', Path.DirectorySeparatorChar) + ".material_config");
                    Directory.CreateDirectory(Path.GetDirectoryName(f));
                    File.WriteAllText(f, ccXml, new UTF8Encoding(false));
                    assetNames.Add(ccPath + ".material_config");
                    seenMat.Add(matPath);
                }

                if (!seenModel.Contains(objPath))
                {
                    seenModel.Add(objPath);
                    byte[] model = Get("model", objPath);
                    if (model == null) { log.WriteLine("MISS model " + objPath); continue; }
                    int geos;
                    byte[] patched = PatchModel(model, out geos);
                    if (patched != null)
                    {
                        string f = Path.Combine(outAssets, objPath.Replace('/', Path.DirectorySeparatorChar) + ".model");
                        Directory.CreateDirectory(Path.GetDirectoryName(f));
                        File.WriteAllBytes(f, patched);
                        assetNames.Add(objPath + ".model");
                    }
                }

                ccmap[unitPath] = ccPath;
                okUnits++;
            }
            catch (Exception ex) { log.WriteLine("FAIL " + unitPath + ": " + ex.Message); }
        }

        // lua/assets.lua: core.lua registers each file with BLT.AssetManager:CreateEntry
        // (a supermod.xml <assets> list was silently ignored by SuperBLT 1.5.3 next to mod.txt)
        var sx = new StringBuilder();
        sx.AppendLine("-- GENERATED by tools/generate.ps1 - files under assets/ registered into the game DB by core.lua");
        sx.AppendLine("return {");
        foreach (var a in assetNames) sx.AppendLine("\t\"" + a + "\",");
        sx.AppendLine("}");
        File.WriteAllText(Path.Combine(modDir, "lua", "assets.lua"), sx.ToString(), new UTF8Encoding(false));
        if (File.Exists(Path.Combine(modDir, "supermod.xml"))) File.Delete(Path.Combine(modDir, "supermod.xml"));

        var lx = new StringBuilder();
        lx.AppendLine("-- GENERATED by tools/generate.ps1 - melee unit -> skin-capable material config");
        lx.AppendLine("return {");
        foreach (var kv in ccmap) lx.AppendLine("\t[\"" + kv.Key + "\"] = \"" + kv.Value + "\",");
        lx.AppendLine("}");
        File.WriteAllText(Path.Combine(modDir, "lua", "ccmap.lua"), lx.ToString(), new UTF8Encoding(false));

        log.WriteLine("Done: " + okUnits + " melee units, " + assetNames.Count + " asset files");
        return okUnits;
    }
}
