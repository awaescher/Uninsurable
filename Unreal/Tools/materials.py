"""Build the native Unreal material library from the same art used in Godot.

From the repo root, after building UninsurableEditor, invoke UnrealEditor with
"$PWD/Unreal/Uninsurable.uproject" -run=pythonscript -script="$PWD/Unreal/Tools/materials.py"
-NullRHI -unattended -nop4 -nosound. Run before opening a fresh checkout or cooking.
Replace -NullRHI with -AllowCommandletRendering for shader validation on this host.
Only the generated /Game/Surfaces subtree is managed here. Keep hand-authored
materials outside it. Source hashes allow incremental texture updates.
"""
from pathlib import Path
import hashlib
import unreal as ue

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "art"
DEST = "/Game/Surfaces"
TOOLS = ue.AssetToolsHelpers.get_asset_tools()
ASSETS = ue.EditorAssetLibrary
LIB = ue.MaterialEditingLibrary
TYPE = ue.CustomMaterialOutputType
PROP = ue.MaterialProperty
COMPRESSION = ue.TextureCompressionSettings
SAMPLER = ue.MaterialSamplerType
SETS = {
    "Aggregate": "concrete_wall_006", "Wool": "poly_wool_herringbone",
    "Leather": "fabric_leather_01", "Stone": "granite_tile", "Granite": "granite_tile_03",
    "Bath": "marble_01", "Alloy": "metal_plate_03",
}
MARBLE = "Marble002_4K-JPG"


def configure(obj, **properties):
    for key, value in properties.items():
        obj.set_editor_property(key, value)
    return obj


def save(asset):
    if not ASSETS.save_loaded_asset(asset, False):
        raise RuntimeError(f"Could not save {asset.get_path_name()}")


def import_map(source):
    stem = source.stem
    normal = stem.endswith(("_NormalGL", "_nor_gl"))
    masks = stem.endswith(("_arm", "_Roughness", "_Displacement")) or stem in ("mineral", "fallout")
    sampler = SAMPLER.SAMPLERTYPE_NORMAL if normal else (
        SAMPLER.SAMPLERTYPE_MASKS if masks else SAMPLER.SAMPLERTYPE_COLOR)
    compression = COMPRESSION.TC_NORMALMAP if normal else (
        COMPRESSION.TC_MASKS if masks else COMPRESSION.TC_DEFAULT)
    folder = DEST + "/Maps"
    target = f"{folder}/{stem}"
    digest = hashlib.sha256(source.read_bytes()).hexdigest()
    if ASSETS.does_asset_exist(target):
        previous = ASSETS.load_asset(target)
        if ASSETS.get_metadata_tag(previous, "SharedArtHash") == digest:
            return previous, sampler

    task = configure(ue.AssetImportTask(), filename=str(source), destination_path=folder,
                     automated=True, replace_existing=True, replace_existing_settings=True,
                     save=False)
    TOOLS.import_asset_tasks([task])
    imported = task.get_objects()
    if len(imported) != 1 or not isinstance(imported[0], ue.Texture2D):
        raise RuntimeError(f"Failed to import {source}")
    texture = configure(imported[0], compression_settings=compression,
                        srgb=not (masks or normal), flip_green_channel=normal,
                        virtual_texture_streaming=False)
    ASSETS.set_metadata_tag(texture, "SharedArtHash", digest)
    save(texture)
    return texture, sampler


def textures():
    jpg = [stem + "_" + suffix for stem in SETS.values()
           for suffix in ("Diffuse", "nor_gl", "arm")]
    jpg += [MARBLE + "_" + suffix for suffix in ("Color", "NormalGL", "Displacement", "Roughness")]
    sources = [ART / "pbr" / (name + ".jpg") for name in jpg]
    sources += [ART / (name + ".png") for name in ("mineral", "verde", "portraits", "fallout")]
    return {path.stem: import_map(path) for path in sources}


MAPS = textures()


def connect(source, target, key):
    node, output = source
    if not LIB.connect_material_expressions(node, output, target, key):
        raise RuntimeError(f"Unconnected {node.get_name()}.{output} -> {target.get_name()}.{key}")


class Surface:
    def __init__(self, family):
        self.family = family
        self.row = {}
        name = "M_" + family
        path = DEST + "/" + name
        if ASSETS.does_asset_exist(path):
            self.material = ASSETS.load_asset(path)
            LIB.delete_all_material_expressions(self.material)
        else:
            self.material = TOOLS.create_asset(name, DEST, ue.Material, ue.MaterialFactoryNew())
        self.translucent = family in ("Glass", "Water", "Glow", "Mark", "Blood", "Dust")
        self.unlit = family in ("Glow", "Dust")
        configure(self.material, two_sided=True, used_with_instanced_static_meshes=True)
        if self.translucent:
            configure(self.material, blend_mode=ue.BlendMode.BLEND_TRANSLUCENT)
            if self.unlit:
                configure(self.material, shading_model=ue.MaterialShadingModel.MSM_UNLIT)
            else:
                configure(self.material, screen_space_reflections=True,
                          translucency_lighting_mode=ue.TranslucencyLightingMode.TLM_SURFACE_PER_PIXEL_LIGHTING)
        self.args = {
            "sTint": self.node("VectorParameter", 1, "RGB", parameter_name="Color",
                               default_value=ue.LinearColor(1, 1, 1, 1)),
            "sFinish": self.node("VectorParameter", 1, "RGBA", parameter_name="Finish",
                                 default_value=ue.LinearColor(.42, 0, 0, 1)),
        }

    def node(self, kind, column, output="", **properties):
        row = self.row.get(column, 0)
        self.row[column] = row + 1
        cls = getattr(ue, "MaterialExpression" + kind)
        node = LIB.create_material_expression(self.material, cls, -530 - column * 390, row * 340)
        return configure(node, **properties), output

    def custom(self, label, column, code, inputs, outputs=None):
        data_type = TYPE.CMOT_FLOAT3 if outputs is not None else TYPE.CMOT_FLOAT2
        expr, _ = self.node("Custom", column, description=label, inputs=[], code=code,
                            output_type=data_type)
        for key, source in inputs.items():
            LIB.add_custom_input(expr, key)
            connect(source, expr, key)
        for key, (kind, _) in (outputs or {}).items():
            LIB.add_custom_output(expr, key, kind)
        return expr, ""

    def local(self):
        # A metre-scaled chart in rest space follows tumbling debris. Use a
        # vertex interpolator so both instanced and regular transforms work.
        chart = self.custom("Rest space", 4, """
float3x3 basis = DFToFloat3x3(GetLocalToWorldDF(Parameters));
float3 p = pos * float3(length(basis[0]),length(basis[1]),length(basis[2])) * .01;
float3 axis = abs(face);
return axis.z >= max(axis.x,axis.y) ? p.xy : float2(axis.y > axis.x ? p.x : p.y, -p.z);
""", {"pos": self.node("PreSkinnedPosition", 5, "RGB"),
      "face": self.node("PreSkinnedNormal", 5, "RGB")})
        interp = self.node("VertexInterpolator", 3, "PS")
        connect(chart, interp[0], "VS")
        return interp

    def floor(self):
        # Unreal +X is Godot -Z. Architectural inlays span multiple tiles.
        return self.custom("Floor plan", 3, "return float2(p.y, -p.x)*.01;",
                           {"p": self.node("WorldPosition", 4, "XY")})

    def uv(self, index=0):
        return self.node("TextureCoordinate", 3, coordinate_index=index)

    def scale(self, uv, expression, **args):
        return self.custom("Pattern", 2, "return " + expression + ";", {"st": uv, **args})

    def sample(self, param, stem, uv):
        asset, sampler = MAPS[stem]
        sample = self.node("TextureSample", 1, "RGB", texture=asset, sampler_type=sampler)
        connect(uv, sample[0], "UVs")
        self.args[param] = sample

    def pbr(self, family, uv, prefix="s"):
        for channel, suffix in (("Color", "Diffuse"), ("Normal", "nor_gl"), ("ARM", "arm")):
            self.sample(prefix + channel, SETS[family] + "_" + suffix, uv)

    def finish(self, body):
        outputs = {}
        if self.unlit:
            end = "return col*max(sFinish.b, 1.);"
        else:
            outputs.update({
                "oNormal": (TYPE.CMOT_FLOAT3, PROP.MP_NORMAL),
                "oMetal": (TYPE.CMOT_FLOAT1, PROP.MP_METALLIC),
                "oRough": (TYPE.CMOT_FLOAT1, PROP.MP_ROUGHNESS),
                "oAO": (TYPE.CMOT_FLOAT1, PROP.MP_AMBIENT_OCCLUSION),
                "oLight": (TYPE.CMOT_FLOAT3, PROP.MP_EMISSIVE_COLOR),
            })
            end = """
oNormal = normalize(n);
oMetal = saturate(metallic);
oRough = clamp(rough,.025,1.);
oAO = saturate(ao);
oLight = glow + col*sFinish.b;
return saturate(col);
"""
        if self.translucent:
            outputs["oAlpha"] = (TYPE.CMOT_FLOAT1, PROP.MP_OPACITY)
            end = "oAlpha = saturate(opacity);\n" + end
        code = """
float3 col = sTint;
float opacity = sFinish.a;
float3 glow = float3(0.,0.,0.);
float3 n = float3(0.,0.,1.);
float metallic = sFinish.g;
float rough = sFinish.r;
float ao = 1.;
""" + body + "\n" + end
        node, _ = self.custom(self.family, 0, code, self.args, outputs)
        outputs[""] = (TYPE.CMOT_FLOAT3, PROP.MP_EMISSIVE_COLOR if self.unlit else PROP.MP_BASE_COLOR)
        for socket, (_, prop) in outputs.items():
            if not LIB.connect_material_property(node, socket, prop):
                raise RuntimeError(f"Failed to bind {self.family}.{socket}")
        if "-nullrhi" not in ue.SystemLibrary.get_command_line().lower():
            errors = LIB.recompile_material(self.material)
            if errors:
                raise RuntimeError(f"Material {self.family} failed to compile: {errors}")
        save(self.material)


def standard_surfaces():
    Surface("Finish").finish("")
    Surface("Glow").finish("")
    Surface("Glass").finish("rough = min(rough,.17);")
    for family, fragment in {
        "Mark": """
col = lerp(float3(.31,.32,.28)*(.3+sMap.r),float3(.003,.004,.004),sMap.b);
rough = .91;
opacity = sMap.g;
""",
        "Blood": """
col = float3(.016,.0006,.001)*(.42+sMap.r);
rough = .28;
opacity = smoothstep(.18,.75,sMap.g)*.93;
""",
        "Dust": "opacity *= sMap.r;",
    }.items():
        s = Surface(family)
        s.sample("sMap", "fallout", s.uv())
        s.finish(fragment)
    s = Surface("Water")
    uv = s.floor()
    clock = s.node("Time", 3)
    s.sample("sBasin", "mineral", s.scale(uv, "st*.127+float2(.008,-.009)*t", t=clock))
    s.sample("sRipple", "mineral", s.scale(uv, "st.yx*.64+float2(.03,-.014)*t", t=clock))
    s.finish("""
float2 wave = sBasin.rg - .5 + .43*(sRipple.gr-.5);
n = float3(wave*.31,1.);
col = lerp(float3(.008,.075,.105),float3(.018,.28,.29),sBasin.g);
rough = .055 + .05*sRipple.b;
metallic = .03;
opacity = .43 + .19*sBasin.g;
""")
    s = Surface("Foliage")
    s.args["sLeaf"] = s.node("VertexColor", 1, "RGB")
    s.sample("sVein", "mineral", s.uv())
    s.finish("""
col *= sLeaf*(.62 + .76*sVein.r);
if (min(col.r,min(col.g,col.b))>.45) col *= float3(.09,.24,.048);
n = float3((sVein.rg-.5)*.23,1.);
rough = .46 + .15*sVein.b;
""")
    s = Surface("Display")
    s.args.update(sUV=s.uv(), sClock=s.node("Time", 1))
    s.finish("""
float scan = .8+.2*sin(sUV.y*440.);
float bar = step(.48,frac(sUV.y*18.)) * step(sUV.x,.49+.38*sin(floor(sUV.y*18.)*47.7));
col = float3(.011,.042,.076);
rough = .18;
glow = (col + float3(.05,.4,.55)*bar)*scan*(1.15+.04*cos(sClock*7.));
""")
    # The wall is assembled from destructible panels. World coordinates
    # keep the moving pattern continuous until an individual panel fails.
    s = Surface("Stage")
    s.args.update(sWorld=s.node("WorldPosition", 1, "XYZ"), sClock=s.node("Time", 1))
    s.finish("""
float2 p = sWorld.yz*.01-float2(0.,5.46);
float2 pixel = p*38.;
float2 st = (floor(pixel)+.5)/38.;
float led = 1.-smoothstep(.26,.5,length(frac(pixel)-.5));
float rad = length(st);
float a = atan2(st.y,st.x+.0001);
float wobble = .097*sin(7.*a-sClock*4.+rad*6.)+.04*cos(a*13.+sClock*4.);
float wave = frac(rad*1.87-sClock*.5+.54*wobble);
float wheel = (1.-smoothstep(.04,.156,abs(wave-.5)))*smoothstep(.59,.85,rad);
float teeth = step(.51,cos(34.*a+sin(sClock)*6.))*step(.79,rad)*step(rad,1.4);
float crest = 1.-smoothstep(.027,.059,abs(rad-.712));
float bar = 1.-smoothstep(.014,.04,abs(st.x-.48*st.y));
float logo = max(crest,bar*(1.-smoothstep(.84,1.,abs(st.y))));
float3 dye = lerp(float3(.036,.16,1.),float3(.99,.004,.191),.5+.5*sin(p.x*1.23-sClock*1.57));
float3 rgb = dye*(.061+wheel*.98+teeth*.31)*(1.-smoothstep(2.4,6.12,rad))+float3(.94,.77,.94)*logo;
col = float3(.024,.012,.031);
glow = rgb*(.23+.77*led)*2.65;
rough = .21;
""")
    s = Surface("Disco")
    s.args.update(sUV=s.uv(), sClock=s.node("Time", 1))
    s.finish("""
float2 tiles = float2(40.,20.)*sUV + float2(sClock*4.14,0.);
float2 d = frac(tiles)-.5;
float2 cell = floor(tiles);
float edge = smoothstep(.435,.49,max(abs(d.x),abs(d.y)));
float k = frac(sin(dot(cell,float2(23.1,42.6)))*914.9);
float3 dye = lerp(float3(.037,.41,.89),float3(.98,.04,.32),step(.51,k));
float flash = pow(max(0.,cos(sClock*2.7+cell.x*.52+cell.y*.78+k*11.)),15.);
col = lerp(float3(.68,.75,.93),float3(.035,.035,.035),edge);
metallic = .95;
rough = .124;
glow = (1.-edge)*(.025+flash*4.25)*dye;
n.xy = d*.18;
""")
    s = Surface("Bindings")
    s.args.update(sUV=s.uv(), sIndex=s.uv(1))
    s.finish("""
float seed = sIndex.x;
float k = frac(sin(seed*13.97)*19542.71);
float j = frac(sin((seed+12.)*13.97)*19542.71);
float rim = smoothstep(.01,.08,min(sUV.x,1.-sUV.x));
col = lerp(lerp(float3(.051,.013,.008),float3(.17,.032,.011),k),
           lerp(float3(.006,.057,.044),float3(.039,.017,.041),k),step(.51,j));
if(j>.9) col = float3(.21,.125,.061);
float band = 1.-smoothstep(.006,.012,min(abs(abs(sUV.y-.51)-.376),abs(abs(sUV.y-.51)-.328)));
float title = step(.51,frac(sin((floor(sUV.y*68.)+seed)*13.97)*19542.71))
            * step(abs(sUV.y-.64),.122)*step(abs(sUV.x-.5),.33);
float foil = max(band,title*.78);
col = lerp(col*(.65+k),float3(.72,.422,.106),foil)*(.74+.25*sin(sUV.x*3.14159))*(.18+.82*rim);
rough = .57-foil*.32;
metallic = .63*foil;
""")


def solids():
    # Physical repeat length, albedo response and normal strength.
    for family, (span, strength, relief) in {
        "Aggregate": (2.3, 4.6, .72), "Stone": (4.8, 1.43, .31),
        "Granite": (3.63, 5.23, .71), "Alloy": (1.24, 10.8, .26),
        "Bath": (4.8, 1.66, .32), "Wool": (.58, 2.71, .72), "Leather": (.41, 2.56, .64),
    }.items():
        s = Surface(family)
        p = s.local()
        s.pbr(family, s.scale(p, f"st/{span}"))
        s.sample("sGrain", "mineral", s.scale(p, "st*.922"))
        s.finish(f"""
float luma = dot(sColor,float3(.27,.64,.09));
col *= (.34+luma*{strength})*(.77+.22*sGrain.r+.06*sGrain.g);
n = float3(sNormal.xy*{relief},sNormal.z);
ao = sARM.r;
rough += (sARM.g-.5)*.24 + (sGrain.b-.5)*.105;
metallic = max(metallic, sARM.b*.5);
""")
    for family in ("Lobby", "Nero"):
        s = Surface(family)
        lobby = family == "Lobby"
        p = s.floor() if lobby else s.local()
        s.args["sPlan"] = p
        uv = s.scale(p, "st/6.6" if lobby else "st/4.3")
        for suffix in ("Color", "NormalGL", "Roughness", "Displacement"):
            s.sample("s" + suffix, MARBLE + "_" + suffix, uv)
        s.sample("sGrain", "mineral", s.scale(p, "st*.97"))
        s.sample("sRock", "verde", s.scale(p, "st*.157"))
        s.finish("""
ao = .48 + .52*sDisplacement.r;
rough = clamp(.085+.71*sRoughness.r+.037*(sGrain.g-.5),.084,.61);
""" + ("""
n = float3(.81*sNormalGL.xy,sNormalGL.z);
float runner = 1.-smoothstep(.765,.78,abs(abs(sPlan.x)-2.4));
col = sColor*float3(.415,.705,.542)*1.32*(.89+.39*sGrain.g) + sRock*float3(.07,.112,.085);
col *= lerp(float3(.94,1.02,1.14),float3(.22,.26,.34),runner);
""" if lobby else """
n = float3(1.35*sNormalGL.xy,sNormalGL.z);
float3 jade = lerp(float3(.39,.75,.49),float3(.92,1.15,.84),saturate(sRock.g*3.1));
col = sColor*jade*2.86*(.89+.39*sGrain.g);
"""))


def architecture():
    for family in ("Oak", "Archive", "Office"):
        s = Surface(family)
        p = s.local() if family == "Oak" else s.floor()
        s.args["sPlan"] = p
        s.sample("sFine", "mineral", s.scale(p, "st*float2(6.7,.37)"))
        s.sample("sKnot", "mineral", s.scale(p, "st*float2(1.43,.101)"))
        s.finish("""
float grain = .43*sKnot.r+.59*sFine.g;
n = float3(.086*(sFine.g-.5),.041*(sKnot.r-.5),1.);
""" + ("col *= .5+grain;" if family == "Oak" else """
float2 board = sPlan/float2(.184,2.56);
board.y += .372*floor(board.x);
float2 gap = min(frac(board),1.-frac(board))*float2(.184,2.56);
float join = 1.-smoothstep(.0,.003,min(gap.x,gap.y));
float shade = frac(sin(dot(floor(board),float2(3.21,6.37)))*154.91);
col = lerp(float3(.168,.063,.029),float3(.39,.187,.095),.28+.5*shade)*(.5+grain)*(1.-.6*join);
ao = 1.-.4*join;
rough = .27+.17*sFine.g;
metallic = .04;
""" + ("""
float edge = abs(sPlan.x)-1.38;
if (edge < 0.) {
    col = float3(.234,.021,.015)*(.56+sFine.r);
    rough = .76;
    float lace = abs(abs(sPlan.x)-1.226);
    if(lace<.016 || abs(lace-.086)<.012 || (lace<.075 && cos(sPlan.y*27.)+.9*sin(lace*80.)>.91))
        col = float3(.48,.239,.045);
}
""" if family == "Archive" else """
float hem = min(2.42-abs(sPlan.x),1.97-abs(frac(sPlan.y/6.4)-.5)*6.4);
if (hem>0. && abs(sPlan.y)<14.9) {
    col = lerp(float3(.029,.039,.043),float3(.092,.102,.107),smoothstep(.03,.065,hem))*(.42+.81*sFine.r+.31*sKnot.g);
    rough = .81;
}
""")))
    for family in ("Garden", "Club"):
        s = Surface(family)
        p = s.floor()
        s.args["sPlan"] = p
        s.sample("sGrain", "mineral", s.scale(p, "st*.97"))
        if family == "Club":
            s.args["sClock"] = s.node("Time", 1)
        s.finish("""
float2 seams = abs(frac(sPlan/.8)-.5);
float seam = smoothstep(.486,.50,max(seams.x,seams.y));
""" + ("""
float wet = smoothstep(.34,.79,sGrain.b);
col = lerp(float3(.044,.089,.084),float3(.14,.211,.17),sGrain.g)*(1.-seam*.57)*(1.-wet*.42);
float border = abs(abs(sPlan.x)-1.63);
float lozenge = border+.216*abs(frac(sPlan.y/.4)-.5);
rough = .43-.28*wet;
if(border<.176) col *= .39;
if(abs(border-.155)<.011 || abs(border-.127)<.005 || abs(lozenge-.096)<.009 || lozenge<.03) {
    col = float3(.43,.279,.108)*(.57+.6*sGrain.g);
    metallic = .83;
    rough = .27;
}
""" if family == "Garden" else """
col = float3(.029,.02,.052)*(.55+.7*sGrain.g);
float pulse = .5+.5*cos(sClock*1.52+floor(sPlan.x/.8)*.72+floor(sPlan.y/.8)*.61);
glow = lerp(float3(.08,.14,.53),float3(.5,.04,.22),pulse)*seam*(.31+1.23*pulse);
rough = .16+.06*sGrain.g;
"""))


def character():
    # Keep the UV1 part mask and painted RGB weights of shaders/skin.gdshader.
    s = Surface("Character")
    uv = s.uv()
    s.args.update(sPart=s.uv(1), sVertex=s.node("VertexColor", 1, "RGB"))
    s.sample("sAtlas", "portraits", uv)
    s.sample("sNoise", "mineral", s.scale(uv, "st*4."))
    s.pbr("Wool", s.scale(uv, "st*2.7"), "w")
    s.pbr("Leather", s.scale(uv, "st*1.14"), "h")
    s.finish("""
float part = round(sPart.x);
col = sVertex;
rough = .54;
if(part==1.) {
    col *= .48+wColor.r*2.71;
    n = wNormal;
    ao = wARM.r;
    rough = .39+.51*wARM.g;
} else if(part==2.) {
    col *= .34+hColor.r*2.56;
    n = hNormal;
    ao = hARM.r;
    rough = .23+.43*hARM.g;
} else if(part==3.) {
    metallic = .76;
    rough = .23;
} else if(part==4. || part==11.) {
    float blot = smoothstep(.55,.89,sNoise.r*.78+sNoise.b*.22);
    col *= .50+.32*sNoise.g+.31*sNoise.b;
    col *= lerp(float3(1.,1.,1.),float3(.54,.18,.21),.73*blot);
    rough = .48+.22*sNoise.b-.22*blot;
    n.xy = (sNoise.rg-.5)*.24;
} else if(part==5.) {
    glow = col*.32;
    rough = .23;
} else if(part==6.) {
    rough = .23+.16*sNoise.g;
    col *= .78+.38*sNoise.g;
} else if(part==7.) {
    float pore = sNoise.r-.5;
    col = lerp(sTint*(.82+.17*sNoise.g+.14*sNoise.b),sAtlas,sVertex.r)*sVertex.g;
    col *= .89+.14*pore;
    n.xy = (sNoise.rg-.5)*.092;
    rough = .54+.085*pore-.12*sVertex.b;
} else if(part==8.) {
    col = sAtlas*sVertex.r;
    rough = .36;
} else if(part==9.) {
    col = lerp(col,dot(col,float3(.31,.59,.10)).xxx,.56)*(.5+.79*sNoise.g);
    rough = .47+.23*sNoise.g;
} else if(part==12.) {
    col = sTint*sVertex*.79*(.85+.17*sNoise.b+.16*sNoise.g);
} else if(part==13.) {
    col *= .63;
    rough = .32;
}
""")


standard_surfaces()
solids()
architecture()
character()
ue.log(f"Generated Uninsurable materials in {DEST}, with {len(MAPS)} shared texture maps.")
