# Rebuilds assets/**/*.material_config: the Election Day box truck material configs with the logo
# materials switched from "decal:DIFFUSE_TEXTURE" (the engine drops those logos at many camera angles
# and distances) to an alpha-tested normal surface (generic:ALPHA_MASKED:DIFFUSE_TEXTURE).
$ErrorActionPreference = 'Stop'
$game = (Resolve-Path "$PSScriptRoot\..\..\..\..\..").Path; $mod = Split-Path $PSScriptRoot
Add-Type -Path "$game\mods\Weapon Skins Everywhere\tools\MeleeSkinGen.cs" -ReferencedAssemblies System.Xml
$flags = [System.Reflection.BindingFlags]'NonPublic,Static'
[MeleeSkinGen].GetMethod('BuildIndex', $flags).Invoke($null, @("$game\assets")) | Out-Null
$get = [MeleeSkinGen].GetMethod('Get', $flags)

$d = 'units/payday2/vehicles/str_vehicle_truck_boxvan_anim_eday'
$cfgs = @('mat_white','mat_red','mat_green','mat_blue','mat_yellow') + @('','_blue','_green','_red','_yellow' | % { "str_vehicle_truck_boxvan_anim_eday$_" })
foreach ($c in $cfgs) {
  $b = $get.Invoke($null, [object[]]@('material_config', "$d/$c"))
  if (-not $b) { "MISS $c"; continue }
  $x = [Text.Encoding]::UTF8.GetString($b)
  $n = ([regex]::Matches($x, 'render_template="decal:DIFFUSE_TEXTURE"')).Count
  # EXTERNAL_ALPHA_REF: the plain ALPHA_MASKED cut-off is far below 0.5 (distance-field logos came out
  # as blobs); this variant takes the cut-off from the material, set to the 0.5 the textures are built for
  $x = [regex]::Replace($x, '(<material\b[^>]*?)render_template="decal:DIFFUSE_TEXTURE"([^>]*)>',
    '$1render_template="generic:ALPHA_MASKED:DIFFUSE_TEXTURE:EXTERNAL_ALPHA_REF"$2>' + "`n        " + '<variable value="0.5" type="scalar" name="alpha_ref"/>')
  $f = "$mod\assets\$d\$c.material_config"
  New-Item -ItemType Directory -Force (Split-Path $f) | Out-Null
  [IO.File]::WriteAllText($f, $x, (New-Object Text.UTF8Encoding $false))
  "$c : $n logo materials switched"
}

# Logo textures, rebuilt for the alpha-tested material (see LogoTex.cs): 4x resolution, alpha stored
# as a distance field (spread 24 texels) so edges stay smooth up close and at every distance.
Add-Type -Path "$game\mods\No Lights\tools\FlareCore.cs","$PSScriptRoot\LogoTex.cs" -ReferencedAssemblies System.Drawing
foreach ($l in 'logo_1_avalon','logo_2_kranich','logo_3_omni','logo_4_hefty') {
  $p = "$d/str_vehicle_truck_${l}_df"
  $src = "$env:TEMP\tle_$l.texture"
  [IO.File]::WriteAllBytes($src, $get.Invoke($null, [object[]]@('texture', $p)))
  $prev = if ($env:TLE_PREVIEW) { "$env:TLE_PREVIEW\$l.png" } else { $null }
  "$l : " + [LogoTex]::Run($src, "$mod\assets\$p.texture", $prev, 4, 0.7, 24)
  Remove-Item $src
}
