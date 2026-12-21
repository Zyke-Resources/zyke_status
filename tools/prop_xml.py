"""CodeWalker XML for the treatment props (copied from zyke_partydrugs_assets/tools/pd_xml.py, 2026-12-21): drawables with one
geometry per material and LOD, embedded composite collision (boxes and cylinders, with the child flags Rockstar's own props carry), the texture dictionary and the ytyp.
`gtafiles convert` turns them into game files"""
import math
import shutil
import subprocess
from pathlib import Path

import numpy as np

MODEL_TAGS = {'High': 'High', 'Med': 'Medium', 'Low': 'Low', 'Vlow': 'VeryLow'}
LOD_ORDER = ('High', 'Med', 'Low', 'Vlow')
# Copied from prop_barrel_01a and prop_tool_bench01: what a prop's bound collides with
COMPOSITE_FLAGS1 = 'MAP_WEAPON, MAP_DYNAMIC, MAP_ANIMAL, MAP_COVER, MAP_VEHICLE'
COMPOSITE_FLAGS2 = ('VEHICLE_NOT_BVH, VEHICLE_BVH, PED, RAGDOLL, ANIMAL, ANIMAL_RAGDOLL, OBJECT, PLANT, PROJECTILE, EXPLOSION, '
                    'FORKLIFT_FORKS, TEST_WEAPON, TEST_CAMERA, TEST_AI, TEST_SCRIPT, TEST_VEHICLE_WHEEL, GLASS')
# Rows of materials.dat (props.md, Material numbers and density): their density in kg/m3 sizes the mass
MATERIALS = {'plastic': (86, 1200), 'plastic_hollow': (87, 875), 'rubber': (93, 1100), 'rubber_hollow': (94, 400),
             'cardboard': (103, 300), 'paper': (105, 700), 'metal_solid_small': (55, 7800), 'metal_solid_medium': (56, 7800), 'metal_solid_large': (57, 7800),
             'metal_hollow_small': (58, 600), 'metal_hollow_medium': (59, 600), 'metal_railing': (65, 1200),
             'sand_compact': (19, 1700), 'concrete': (1, 2400)}


def fmt(x):
    s = f'{float(x):.6f}'.rstrip('0').rstrip('.')

    return '0' if (s in ('-0', '')) else s


def vec(tag, v, indent):
    return f'{indent}<{tag} x="{fmt(v[0])}" y="{fmt(v[1])}" z="{fmt(v[2])}" />'


def colour(amb, base):
    """Vertex colour: natural and artificial ambient scaled by the vertex's occlusion, blue and alpha as given"""
    r, g, b, a = base

    return f'{int(round(r * amb))} {int(round(g * amb))} {b} {a}'


def geometry_xml(index, mesh, base_colour):
    lo, hi = mesh.bounds()
    rows = []
    for p, n, uv, amb, t in zip(mesh.p, mesh.n, mesh.uv, mesh.amb, mesh.t):
        rows.append('       ' + '   '.join([' '.join(fmt(x) for x in p), ' '.join(fmt(x) for x in n), colour(amb, base_colour),
                                           ' '.join(fmt(x) for x in uv), ' '.join(fmt(x) for x in t)]))
    index_rows = ['       ' + ' '.join(str(x) for x in mesh.idx[r:r + 24]) for r in range(0, len(mesh.idx), 24)]

    return f'''    <Item>
     <ShaderIndex value="{index}" />
     <BoundingBoxMin x="{fmt(lo[0])}" y="{fmt(lo[1])}" z="{fmt(lo[2])}" w="{fmt(lo[0])}" />
     <BoundingBoxMax x="{fmt(hi[0])}" y="{fmt(hi[1])}" z="{fmt(hi[2])}" w="{fmt(hi[0])}" />
     <VertexBuffer>
      <Flags value="0" />
      <Layout type="GTAV1">
       <Position />
       <Normal />
       <Colour0 />
       <TexCoord0 />
       <Tangent />
      </Layout>
      <Data>
''' + '\n'.join(rows) + '''
      </Data>
     </VertexBuffer>
     <IndexBuffer>
      <Data>
''' + '\n'.join(index_rows) + '''
      </Data>
     </IndexBuffer>
    </Item>'''


# A look's shader: the effect it runs (the drawable's shader name), its preset file and the preset's draw bucket
# (props.md, Shaders and Materials: the bucket is what a LOD's Flags mask is made of). The name is the effect, not the
# preset: normal_spec_alpha.sps and normal_spec_cutout.sps are presets of normal_spec, as CodeWalker's Shaders.xml
# lists them and as Sollumz and cbrp_jail_assets/tools/kitchen_xml.py write them
SHADERS = {'normal_spec': ('normal_spec', 'normal_spec.sps', 0), 'normal_spec_alpha': ('normal_spec', 'normal_spec_alpha.sps', 1),
           'normal_spec_cutout': ('normal_spec', 'normal_spec_cutout.sps', 3), 'emissive': ('emissive', 'emissive.sps', 0),
           # A palette tints it: SetObjectTextureVariation picks the row, vertex blue the column (props.md, Tint palettes)
           'normal_spec_tnt': ('normal_spec_tnt', 'normal_spec_tnt.sps', 0),
           # The same palette on a see-through material, drawn in the alpha pass; it has no spec map (a liquid in its vessel)
           'normal_tnt_alpha': ('normal_tnt_alpha', 'normal_tnt_alpha.sps', 1)}
TINTED = ('normal_spec_tnt', 'normal_tnt_alpha')
BUCKET = {kind: bucket for kind, (_, _, bucket) in SHADERS.items()}


def tex_names(txd, mat, look):
    """The sampler textures of a material: its own maps, or the ones named in look['tex'] (shared sheets)"""
    names = {k: f'{txd}_{mat}_{k}' for k in ('d', 'n', 's')}
    names.update({k: f'{txd}_{v}' for k, v in look.get('tex', {}).items()})
    # 'raw' names a texture as it is: one embedded in the drawable itself (a DUI screen's own page)
    names.update(look.get('raw', {}))

    return names


def shader_xml(txd, mat, look):
    kind = look.get('shader', 'normal_spec')
    names = tex_names(txd, mat, look)
    lines = []
    if (kind == 'emissive'):
        lines.append(f'     <Item name="DiffuseSampler" type="Texture">\n      <Name>{names["d"]}</Name>\n     </Item>')
        lines += ['     <Item name="matMaterialColorScale" type="Vector" x="1" y="0" z="0" w="1" />',
                  '     <Item name="HardAlphaBlend" type="Vector" x="1" y="0" z="0" w="0" />',
                  '     <Item name="useTessellation" type="Vector" x="0" y="0" z="0" w="0" />',
                  f'     <Item name="emissiveMultiplier" type="Vector" x="{fmt(look.get("emissive", 1.0))}" y="0" z="0" w="0" />',
                  '     <Item name="globalAnimUV1" type="Vector" x="0" y="1" z="0" w="0" />',
                  '     <Item name="globalAnimUV0" type="Vector" x="1" y="0" z="0" w="0" />']
    else:
        samplers = (('DiffuseSampler', 'd'), ('BumpSampler', 'n')) + ((('SpecSampler', 's'),) if (kind != 'normal_tnt_alpha') else ())
        for sampler, suffix in samplers:
            lines.append(f'     <Item name="{sampler}" type="Texture">\n      <Name>{names[suffix]}</Name>\n     </Item>')
        if (kind in TINTED):
            lines.append(f'     <Item name="TintPaletteSampler" type="Texture">\n      <Name>{txd}_{look["palette"]}</Name>\n     </Item>')
        lines += ['     <Item name="HardAlphaBlend" type="Vector" x="1" y="0" z="0" w="0" />',
                  '     <Item name="useTessellation" type="Vector" x="0" y="0" z="0" w="0" />',
                  f'     <Item name="wetnessMultiplier" type="Vector" x="{fmt(look.get("wet", 1))}" y="0" z="0" w="0" />',
                  f'     <Item name="bumpiness" type="Vector" x="{fmt(look["bump"])}" y="0" z="0" w="0" />']
        if (kind != 'normal_tnt_alpha'):
            lines.append('     <Item name="specMapIntMask" type="Vector" x="1" y="1" z="1" w="0" />')
        lines += [f'     <Item name="specularIntensityMult" type="Vector" x="{fmt(look["spec"])}" y="0" z="0" w="0" />',
                  f'     <Item name="specularFalloffMult" type="Vector" x="{fmt(look["falloff"])}" y="0" z="0" w="0" />',
                  f'     <Item name="specularFresnel" type="Vector" x="{fmt(look["fresnel"])}" y="0" z="0" w="0" />']
        if (kind in TINTED):
            lines.append('     <Item name="tintPaletteSelector" type="Vector" x="0" y="0" z="0" w="0" />')

    effect, preset, bucket = SHADERS[kind]

    return (f'   <Item>\n    <Name>{effect}</Name>\n    <FileName>{preset}</FileName>\n    <RenderBucket value="{bucket}" />\n'
            '    <Parameters>\n' + '\n'.join(lines) + '\n    </Parameters>\n   </Item>')


def box_child(c):
    """One collision child: a Box (half sizes) or a Cylinder (radius, half height along its own Y), placed by a
    rotation and a centre. The margin sits inside the shape, as phBoundBox keeps it"""
    rot, centre = c['rot'], c['at']
    if (c['type'] == 'Box'):
        half = np.asarray(c['half'], float)
        volume = float(np.prod(half * 2))
        size = half * 2
        inertia = np.array([size[1] ** 2 + size[2] ** 2, size[0] ** 2 + size[2] ** 2, size[0] ** 2 + size[1] ** 2]) / 12
        lo, hi = -half, half
        margin = min(0.005, float(half.min()) * 0.5)
    else:
        r, h = c['radius'], c['half_height']
        volume = math.pi * r * r * 2 * h
        inertia = np.array([(3 * r * r + (2 * h) ** 2) / 12, r * r / 2, (3 * r * r + (2 * h) ** 2) / 12])
        lo, hi = np.array([-r, -h, -r]), np.array([r, h, r])
        margin = min(0.04, r * 0.25)
    radius = float(np.linalg.norm(hi))
    rows = [f'{fmt(rot[0][i])} {fmt(rot[1][i])} {fmt(rot[2][i])} 0' for i in range(3)]
    rows.append(f'{fmt(centre[0])} {fmt(centre[1])} {fmt(centre[2])} 1')
    index = MATERIALS[c['material']][0]
    # The child's corners in model space, for the composite's box
    corners = np.array([[sx, sy, sz] for sx in (lo[0], hi[0]) for sy in (lo[1], hi[1]) for sz in (lo[2], hi[2])]) @ np.asarray(rot).T + centre
    xml = f'''   <Item type="{c['type']}">
{vec('BoxMin', lo, '    ')}
{vec('BoxMax', hi, '    ')}
    <BoxCenter x="0" y="0" z="0" />
    <SphereCenter x="0" y="0" z="0" />
    <SphereRadius value="{fmt(radius)}" />
    <Margin value="{fmt(margin)}" />
    <Volume value="{fmt(volume)}" />
{vec('Inertia', inertia, '    ')}
    <MaterialIndex value="{index}" />
    <MaterialColourIndex value="0" />
    <ProceduralID value="0" />
    <RoomID value="0" />
    <PedDensity value="0" />
    <UnkFlags value="18" />
    <PolyFlags value="0" />
    <UnkType value="1" />
    <CompositeTransform>
''' + '\n'.join('     ' + r for r in rows) + f'''
    </CompositeTransform>
    <CompositeFlags1>{COMPOSITE_FLAGS1}</CompositeFlags1>
    <CompositeFlags2>{COMPOSITE_FLAGS2}</CompositeFlags2>
   </Item>'''

    return xml, volume, inertia, corners, MATERIALS[c['material']][1]


def bounds_xml(children):
    items, volumes, centres, lows, highs, masses = [], [], [], [], [], []
    for c in children:
        xml, volume, _, corners, density = box_child(c)
        items.append(xml)
        volumes.append(volume)
        centres.append(np.asarray(c['at'], float))
        lows.append(corners.min(0))
        highs.append(corners.max(0))
        masses.append(volume * density)
    lo, hi = np.min(lows, axis=0), np.max(highs, axis=0)
    total = sum(volumes)
    cg = sum(v * c for v, c in zip(volumes, centres)) / total
    ext = hi - lo
    inertia = np.array([ext[1] ** 2 + ext[2] ** 2, ext[0] ** 2 + ext[2] ** 2, ext[0] ** 2 + ext[1] ** 2]) / 12
    radius = float(np.linalg.norm(np.maximum(np.abs(lo - cg), np.abs(hi - cg))))
    xml = f''' <Bounds type="Composite">
{vec('BoxMin', lo, '  ')}
{vec('BoxMax', hi, '  ')}
{vec('BoxCenter', (lo + hi) / 2, '  ')}
{vec('SphereCenter', cg, '  ')}
  <SphereRadius value="{fmt(radius)}" />
  <Margin value="0" />
  <Volume value="{fmt(total)}" />
{vec('Inertia', inertia, '  ')}
  <MaterialIndex value="0" />
  <MaterialColourIndex value="0" />
  <ProceduralID value="0" />
  <RoomID value="0" />
  <PedDensity value="0" />
  <UnkFlags value="0" />
  <PolyFlags value="0" />
  <UnkType value="1" />
  <Children>
''' + '\n'.join(items) + '''
  </Children>
 </Bounds>'''

    return xml, {'mass_kg': round(sum(masses), 1), 'box_min': lo, 'box_max': hi}


def embedded_xml(embedded):
    """The drawable's own texture dictionary: {texture name: (usage, w, h, mips, format)}. CodeWalker reads the DDS
    files from a folder named after the drawable, next to its XML. The game names this dictionary after the model, so
    a script swaps one with AddReplaceTexture(<model>, <texture>, ...) without touching the other models"""
    if (not embedded):
        return ''
    items = []
    for tex, (usage, w, h, mips, form) in embedded.items():
        items.append(f'''   <Item>
    <Name>{tex}</Name>
    <Unk32 value="128" />
    <Usage>{usage}</Usage>
    <UsageFlags>UNK24</UsageFlags>
    <ExtraFlags value="0" />
    <Width value="{w}" />
    <Height value="{h}" />
    <MipLevels value="{mips}" />
    <Format>D3DFMT_{form}</Format>
    <FileName>{tex}.dds</FileName>
   </Item>''')

    return '  <TextureDictionary>\n' + '\n'.join(items) + '\n  </TextureDictionary>\n'


def drawable_xml(path, name, txd, lods, looks, lod_dist, base_colour, collision=None, embedded=None):
    """lods: {'High': Parts, ...}. Writes <name>.ydr.xml and returns its box, sphere and collision summary. embedded:
    textures the drawable carries itself (embedded_xml)"""
    mats = []
    for parts in lods.values():
        for mat, mesh in parts.items():
            if (len(mesh) and mat not in mats):
                mats.append(mat)
    lo, hi = np.full(3, 1e9), np.full(3, -1e9)
    models = []
    for lod in LOD_ORDER:
        if (lod not in lods):
            continue
        geoms = []
        for mat, mesh in lods[lod].items():
            if (not len(mesh)):
                continue
            mesh.finish()
            a, b = mesh.bounds()
            lo, hi = np.minimum(lo, a), np.maximum(hi, b)
            assert len(mesh.p) < 65535, f'{name} {lod} {mat}: {len(mesh.p)} vertices'
            geoms.append(geometry_xml(mats.index(mat), mesh, base_colour))
        tag = MODEL_TAGS[lod]
        models.append(f''' <DrawableModels{tag}>
  <Item>
   <RenderMask value="255" />
   <Flags value="0" />
   <HasSkin value="0" />
   <BoneIndex value="0" />
   <Unknown1 value="0" />
   <Geometries>
''' + '\n'.join(geoms) + f'''
   </Geometries>
  </Item>
 </DrawableModels{tag}>''')
    centre = (lo + hi) / 2
    radius = float(np.linalg.norm(hi - lo) / 2)
    dists = '\n'.join(f' <LodDist{lod} value="{lod_dist[lod] if (lod in lods) else 9998}" />' for lod in LOD_ORDER)
    def mask(lod):
        bits = 0
        for mat, mesh in lods[lod].items():
            if (len(mesh)):
                bits |= 1 << BUCKET[looks[mat].get('shader', 'normal_spec')]

        return bits

    flags = '\n'.join(f' <Flags{lod} value="{mask(lod) if (lod in lods) else 0}" />' for lod in LOD_ORDER)
    bound, summary = ('', None) if (not collision) else bounds_xml(collision)
    xml = f'''<?xml version="1.0" encoding="UTF-8"?>
<Drawable>
 <Name>{name}</Name>
{vec('BoundingSphereCenter', centre, ' ')}
 <BoundingSphereRadius value="{fmt(radius)}" />
{vec('BoundingBoxMin', lo, ' ')}
{vec('BoundingBoxMax', hi, ' ')}
{dists}
{flags}
 <ShaderGroup>
''' + embedded_xml(embedded) + '''  <Shaders>
''' + '\n'.join(shader_xml(txd, mat, looks[mat]) for mat in mats) + '''
  </Shaders>
 </ShaderGroup>
''' + '\n'.join(models) + '\n' + (bound + '\n' if (bound) else '') + ''' <Lights />
</Drawable>
'''
    (path / f'{name}.ydr.xml').write_text(xml)

    return {'lo': lo, 'hi': hi, 'centre': centre, 'radius': radius, 'collision': summary, 'materials': mats}


def ytyp_xml(path, ytyp, archetypes):
    """archetypes: (name, box, lod_dist, flags, has_collision, texture dictionary): each model names the dictionary of
    its own group, so holding a straw loads the hand props' few maps and not the gas tank's"""
    items = []
    for name, box, lod_dist, flags, physics, txd in archetypes:
        lo, hi = box['lo'], box['hi']
        if (box['collision']):
            lo, hi = np.minimum(lo, box['collision']['box_min']), np.maximum(hi, box['collision']['box_max'])
        centre = (lo + hi) / 2
        items.append(f'''  <Item type="CBaseArchetypeDef">
   <lodDist value="{lod_dist}" />
   <flags value="{flags}" />
   <specialAttribute value="0" />
{vec('bbMin', lo, '   ')}
{vec('bbMax', hi, '   ')}
{vec('bsCentre', centre, '   ')}
   <bsRadius value="{fmt(np.linalg.norm(hi - lo) / 2)}" />
   <hdTextureDist value="15" />
   <name>{name}</name>
   <textureDictionary>{txd}</textureDictionary>
   <clipDictionary />
   <drawableDictionary />
   <physicsDictionary>{name if (physics) else ''}</physicsDictionary>
   <assetType>ASSET_TYPE_DRAWABLE</assetType>
   <assetName>{name}</assetName>
   <extensions />
  </Item>''')
    (path / f'{ytyp}.ytyp.xml').write_text('<?xml version="1.0" encoding="UTF-8"?>\n<CMapTypes>\n <extensions />\n <archetypes>\n' + '\n'.join(items)
                                           + f'\n </archetypes>\n <name>{ytyp}</name>\n <dependencies />\n <compositeEntityTypes itemType="CCompositeEntityType" />\n</CMapTypes>\n')


def ytd_xml(path, txd, maps):
    """maps: {texture name: (usage, w, h, mips, format[, usage flags])}"""
    items = []
    for name, entry in maps.items():
        usage, w, h, mips, form = entry[:5]
        flags = entry[5] if (len(entry) > 5) else 'UNK24'
        items.append(f''' <Item>
  <Name>{name}</Name>
  <Unk32 value="128" />
  <Usage>{usage}</Usage>
  <UsageFlags>{flags}</UsageFlags>
  <ExtraFlags value="0" />
  <Width value="{w}" />
  <Height value="{h}" />
  <MipLevels value="{mips}" />
  <Format>D3DFMT_{form}</Format>
  <FileName>{name}.dds</FileName>
 </Item>''')
    (path / f'{txd}.ytd.xml').write_text('<?xml version="1.0" encoding="UTF-8"?>\n<TextureDictionary>\n' + '\n'.join(items) + '\n</TextureDictionary>\n')


def write_dds(img, path, preview=None):
    """A DXT1 DDS (RGB) or DXT5 DDS (RGBA) with mips down to 4 px (ImageMagick), and a PNG copy. Returns w, h, mip
    count and the format"""
    img = np.clip(img, 0, 255).astype(np.uint8)
    if (img.ndim == 2):
        img = np.dstack([img] * 3)
    h, w, c = img.shape
    mips = int(np.log2(min(w, h))) - 2
    raw, form = ('rgba', 'DXT5') if (c == 4) else ('rgb', 'DXT1')
    subprocess.run(['convert', '-size', f'{w}x{h}', '-depth', '8', f'{raw}:-', '-define', f'dds:compression={form.lower()}',
                    '-define', f'dds:mipmaps={mips}', str(path)], input=img.tobytes(), check=True)
    if (preview):
        subprocess.run(['convert', '-size', f'{w}x{h}', '-depth', '8', f'{raw}:-', '-define', 'png:exclude-chunks=all', str(preview)],
                       input=img.tobytes(), check=True)

    return w, h, mips + 1, form


def write_palette(rgb, path, preview=None):
    """A tint palette: uncompressed A8R8G8B8 with one mip, or the game samples white (props.md, Tint palettes). Returns
    the ytd entry's (usage, w, h, mips, format, flags)"""
    import struct
    h, w, _ = rgb.shape
    rgba = np.concatenate([np.clip(rgb, 0, 255), np.full((h, w, 1), 255.0)], -1)
    head = struct.pack('<4s7I44x13I', b'DDS ', 124, 0x100F, h, w, w * 4, 0, 1, 32, 0x41, 0, 32, 0x00FF0000, 0x0000FF00, 0x000000FF, 0xFF000000, 0x1000,
                       0, 0, 0, 0)
    Path(path).write_bytes(head + np.round(rgba[..., [2, 1, 0, 3]]).astype(np.uint8).tobytes())
    if (preview):
        subprocess.run(['convert', '-size', f'{w}x{h}', '-depth', '8', 'rgb:-', '-filter', 'point', '-resize', '800%', '-define', 'png:exclude-chunks=all',
                        str(preview)], input=np.round(np.clip(rgb, 0, 255)).astype(np.uint8).tobytes(), check=True)

    return 'TINTPALETTE', w, h, 1, 'A8R8G8B8', 'NOT_HALF, X64, UNK24'


def convert(sources, out):
    out.mkdir(parents=True, exist_ok=True)
    result = subprocess.run(['gtafiles', 'convert', *map(str, sources), '--to', str(out)], capture_output=True, text=True)
    print(result.stdout[-4000:])
    if (result.returncode != 0):
        print(result.stderr[-4000:])
        raise SystemExit(f'gtafiles convert failed ({result.returncode})')

    return result.stdout


def place(src, dst):
    """A new inode, so FXServer's hard-linked stream cache never sees a half-written file (props.md, Layout and Files)"""
    dst = Path(dst)
    dst.parent.mkdir(parents=True, exist_ok=True)
    tmp = Path(str(dst) + '.new')
    shutil.copyfile(src, tmp)
    tmp.replace(dst)
