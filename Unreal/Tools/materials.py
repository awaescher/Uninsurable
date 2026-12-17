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
    sources += [ART / (name + ".png") for name in ("mineral", "verde", "portraits", "visitor_face", "fallout")]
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
        self.translucent = family in ("Glass", "Pane", "Water", "Glow", "Mark", "Blood", "Dust")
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

    def local(self, masonry=False, granite=False):
        # Match shaders/onyx.gdshader. Intact instances supply their pivot.
        # Promoted and detached pieces keep the original anchor in primitive
        # data so changing the pose never moves the pattern across the stone.
        inputs = {"pos": self.node("PreSkinnedPosition", 5, "RGB"),
                  "face": self.node("PreSkinnedNormal", 5, "RGB")}
        code = """
FDFMatrix world = GetLocalToWorldDF(Parameters);
float3x3 basis = DFToFloat3x3(world);
float3 size = float3(length(basis[0]),length(basis[1]),length(basis[2]));
float3 axis = abs(face);
bool top = axis.z > .68;
bool side = !top && axis.y > axis.x;
float3 p = pos * size * .01;
"""
        if masonry:
            inputs["anchor"] = self.node("VectorParameter", 5, "RGBA", parameter_name="StoneOrigin",
                                         use_custom_primitive_data=True, primitive_data_index=0,
                                         default_value=ue.LinearColor(0, 0, 0, 0))
            code += """
float3 origin = anchor.w > .5 ? anchor.xyz : (world.PostTranslation + world.M[3].xyz) * .01;
"""
            if granite:
                # This scan contains six tiles. Crossing cell borders adds
                # false grout lines, particularly visible on broken columns.
                code += """
float3 source = float3(origin.y,origin.z,-origin.x);
float2 sheet = float2(3.,2.);
float2 cell = floor(float2(dot(source,float3(3.,7.,2.)),dot(source,float3(8.,3.,5.))));
cell -= floor(cell / sheet) * sheet;
float2 ext = float2(side ? size.x : size.y, top ? size.x : size.z);
float2 fit = float2(.301,.465) / max(ext,.001);
float2 tile = float2(side ? -p.x : p.y, top ? p.x : -p.z);
return (cell + .5) / sheet + tile * min(fit.x,fit.y) * .63;
"""
            else:
                code += "p += origin;\n"
        if not granite:
            code += "return float2(side ? -p.x : p.y, top ? -p.x : p.z);"
        chart = self.custom("Rest space", 4, code, inputs)
        interp = self.node("VertexInterpolator", 3, "PS")
        connect(chart, interp[0], "VS")
        return interp

    def fracture(self, grain="sGrain"):
        # The source mesh stores exposed depth in inverse alpha and the
        # pale broken lip in red. Reuse its grain sample on the unpolished cut.
        paint, _ = self.node("VertexColor", 1)
        # Reuse a single physical chart for the interior. This also keeps
        # crushed stone the same scale under marble, timber and granite.
        bed = self.scale(self.local(masonry=True), "st*1.73")
        self.sample("sCut", "concrete_wall_006_Diffuse", bed)
        self.sample("sPores", "concrete_wall_006_nor_gl", bed)
        self.args.update(sLip=(paint, "R"), sCover=(paint, "A"),
                         sPosition=self.node("WorldPosition", 1, "XYZ"))
        return """
float chip = saturate(1. - sCover);
float rim = smoothstep(.002,.15,chip);
float lip = 1. - smoothstep(.12,.34,sLip);
float3 grit = """ + grain + """;
float3 raw = lerp(float3(.38,.37,.33),float3(.112,.107,.094),smoothstep(.2,.8,chip));
raw = (raw + float3(.063,.06,.054)*lip) * (.44+.76*grit.b+.38*grit.r);
float pebble = smoothstep(.34,.59,sCut.r+.22*grit.b);
float grainAO = clamp(.53+sCut.g*1.82+grit.r*.22,.38,1.34);
raw = lerp(raw,float3(.34,.32,.282),.41*pebble)*grainAO;
raw *= lerp(.84,.59,smoothstep(.22,.96,chip)*(1.-pebble));
col = lerp(col,raw,rim);
rough = lerp(rough,.84+.13*grit.g,rim);
metallic *= 1.-rim;
ao *= 1.-.54*chip;
glow *= 1.-rim;
float3 cut = float3((grit.rg-.5)*.31+sPores.xy*.53,1.);
#if PIXELSHADER
// The crater mesh retains the uncut face normals for UV projection.
// Only its exposed interior should be lit along the actual cut slope.
float3 slope = cross(ddx(sPosition),ddy(sPosition));
slope = mul(Parameters.TangentToWorld, slope);
slope *= rsqrt(max(dot(slope,slope),1.e-10));
cut.xy += slope.xy * sign(slope.z);
cut.z = max(abs(slope.z),.14);
#endif
n = lerp(n,cut,rim);
"""

    def clock(self):
        return self.node("ScalarParameter", 3, parameter_name="SimTime")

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
        if self.family == "Nappa":
            # Broad room lights must leave the dark hide and creases readable.
            outputs["oSpecular"] = (TYPE.CMOT_FLOAT1, PROP.MP_SPECULAR)
            end = "oSpecular = lerp(.19,.34,ao);\n" + end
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


def pool_surface():
    s = Surface("Water")
    uv = s.floor()
    clock = s.clock()
    wave_inputs = {
        "pointWS": s.node("WorldPosition", 5, "XYZ"),
        "sim": clock,
        "waveCount": s.node("ScalarParameter", 5, parameter_name="WaveCount"),
    }
    for key in ["Flows"] + [f"Wave{i}" for i in range(16)]:
        wave_inputs[key] = s.node("VectorParameter", 5, "RGBA", parameter_name=key,
                                  default_value=ue.LinearColor(0, 0, 0, 0))
    # Evaluate the 16 simulation impulses once per vertex. Carry the
    # derivative and foam into the pixel stage, including the side pools.
    offset, _ = s.custom("Therma surface", 4, """
float4 waves[16] = {""" + ",".join(f"Wave{i}" for i in range(16)) + """};
float2 p = float2(pointWS.y,-pointWS.x)*.01;
float rise = .009*sin(dot(p,float2(2.4,3.8))+sim*1.44)+.005*cos(dot(p,float2(5.1,-3.3))+sim*1.94);
float2 slope = float2(0.,0.);
float foam = 0.;
[loop] for (int i=0; i<(int)waveCount; ++i) {
    float2 delta = p-waves[i].xy;
    float r = length(delta);
    float age = max(sim-waves[i].z,0.);
    float amp = waves[i].w;
    float front = age*(2.5+.55*amp)-r;
    float env = amp*exp(-abs(front-.13)*2.65-age*1.36)/(1.+r*.32);
    rise += env*.109*sin(front*15.3);
    slope += env*delta/max(.08,r)*cos(front*15.3)*.31;
    foam += env*.84+amp*.63*exp(-age*3.6-r*1.85);
}
float2 d = p-sign(p)*float2(6.92,7.2);
float dist = length(d);
float spring = Flows[(p.x>0.?2:0)+(p.y>0.?1:0)]*exp(-dist*1.93);
rise += .039*spring*sin(dist*22.-sim*9.);
slope += .16*spring*cos(dist*22.-sim*9.)*d/max(.01,dist);
foam += spring*(.68+.19*sin(33.*dist-sim*5.));
float edge = saturate(max(min(3.2-abs(p.x),12.8-abs(p.y)),min(8.-abs(p.x),.8-abs(abs(p.y)-7.2)))*5.);
ripple = float3(slope,foam);
return float3(0.,0.,clamp(rise,-.24,.34)*100.*edge);
""", wave_inputs, {"ripple": (TYPE.CMOT_FLOAT3, None)})
    if not LIB.connect_material_property(offset, "", PROP.MP_WORLD_POSITION_OFFSET):
        raise RuntimeError("Missing surface displacement")
    interp = s.node("VertexInterpolator", 3, "PS")
    connect((offset, "ripple"), interp[0], "VS")
    s.args.update(sSurf=interp, sView=s.node("CameraVectorWS", 1))
    s.sample("sBasin", "mineral", s.scale(uv, "st*.127+float2(.008,-.009)*t", t=clock))
    s.sample("sRipple", "mineral", s.scale(uv, "st.yx*.64+float2(.03,-.014)*t", t=clock))
    s.finish("""
float2 wave = sBasin.rg - .5 + .43*(sRipple.gr-.5);
float fresnel = pow(1.-saturate(abs(sView.z)),3.75);
float foam = smoothstep(.081,.95,sSurf.z*(.14+1.9*sRipple.b));
n = float3(wave*.27+sSurf.xy*1.26,1.);
col = lerp(float3(.003,.054,.083),float3(.013,.24,.254),sBasin.g);
col = lerp(col,float3(.69,.87,.82),foam);
rough = .036 + .041*sRipple.b + .35*foam;
metallic = .04;
opacity = saturate(.34 + .14*sBasin.g + .32*fresnel + .69*foam);
""")


def standard_surfaces():
    Surface("Finish").finish("")
    Surface("Glow").finish("")
    # The simulation's frosted panels use a generated soft edge and two
    # tubes. Evaluate the same pattern analytically and retain surface light.
    s = Surface("Diffuser")
    s.args["sUV"] = s.uv()
    s.finish("""
float2 p = abs(sUV*2. - 1.);
float d = max(p.x,p.y);
float tube = exp(-4.3*(p.x-.48)*(p.x-.48));
float profile = (.77+.23*tube)*(.99-.29*d*d*d-.16*smoothstep(.88,1.,d));
col *= .36 * profile * profile;
rough = .44;
""")
    Surface("Glass").finish("rough = min(rough,.17);")
    # Etched glass follows the original pane UVs through every new opening.
    # The unmarked faces remain transparent. Preserve separate canopy glass.
    s = Surface("Pane")
    s.args.update(sUV=s.uv(), sView=s.node("CameraVectorWS", 1))
    s.sample("sWipe", "mineral", s.scale(s.uv(), "st*float2(2.4,.51)"))
    s.finish("""
float2 border = min(sUV,1.-sUV);
float edge = 1.-smoothstep(.002,.004,min(border.x,border.y));
float stripe = 1.-smoothstep(.012,.017,abs(abs(sUV.y-.47)-.031));
float etch = step(.51,frac(sUV.x*18.))*(1.-smoothstep(.002,.006,abs(sUV.y-.386)));
float mark = max(edge,max(etch,stripe));
if(opacity<.1) {
    float film = 1.-smoothstep(.036,.04,abs(sUV.y-.525));
    float fin = 1.-smoothstep(.001,.002,abs(sUV.y-.578));
    mark = max(edge,max(fin,film*step(.32,frac((sUV.x+.43*sUV.y)*63.))*.52));
}
float grazing = 1.-saturate(abs(dot(Parameters.TangentToWorld[2],sView)));
col = lerp(col,float3(.69,.86,.81),mark);
float smudge = smoothstep(.41,.78,sWipe.b)*(.21+.79*sWipe.g);
float polish = smoothstep(.04,.18,min(border.x,border.y));
rough = .039+.32*mark+smudge*(.066-.044*polish);
n.xy = .009*(sWipe.gr-.5);
metallic = .045;
opacity = opacity*.68 + .52*pow(grazing,4.) + .42*mark + smudge*.023;
col *= lerp(float3(.45,.74,.72),float3(1.,1.,1.),mark);
""")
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
        "Dust": """
float2 sheet = sUV*2.-1.;
float distance2 = dot(sheet,sheet);
float hot = saturate(sFinish.b-1.);
float billow = 1.-smoothstep(.10,.99,distance2+.29*(sGrain.b-.5));
float veil = sMap.r*billow*(.59+.87*sGrain.g);
float core = exp(-6.4*distance2);
opacity *= sSoft*lerp(veil,core,hot);
col *= lerp(.69+.64*sGrain.r,.69+core,hot);
""",
    }.items():
        s = Surface(family)
        s.sample("sMap", "fallout", s.uv())
        if family == "Dust":
            s.args.update(sUV=s.uv(), sSoft=s.node("DepthFade", 1, fade_distance_default=8.0))
            s.sample("sGrain", "mineral", s.scale(s.uv(), "st*.58"))
        s.finish(fragment)
    pool_surface()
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
    s.args.update(sUV=s.uv(), sClock=s.clock())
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
    s.args.update(sWorld=s.node("WorldPosition", 1, "XYZ"), sClock=s.clock())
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
    s.args.update(sUV=s.uv(), sClock=s.clock())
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
    # Each authored group has its own height. Quantise that rest dimension
    # to seed all seven covers without changing editions when a shelf moves.
    order, _ = s.custom("Book profiles", 4, """
float3x3 basis = DFToFloat3x3(GetLocalToWorldDF(Parameters));
float shelf = round(length(basis[2])*10000.);
float seed = shelf+indexUV.x*17.;
float3 dye = frac(sin(seed*float3(.311,.197,.643))*float3(945.1,1724.3,739.4));
profile = dye;
return basis[2]*(-.17*dye.r*(pos.z+50.)) - basis[0]*pos.x*.105*dye.b;
""", {"pos": s.node("PreSkinnedPosition", 5, "RGB"), "indexUV": s.uv(1)},
                        {"profile": (TYPE.CMOT_FLOAT3, None)})
    if not LIB.connect_material_property(order, "", PROP.MP_WORLD_POSITION_OFFSET):
        raise RuntimeError("Missing bindings relief")
    interp = s.node("VertexInterpolator", 3, "PS")
    connect((order, "profile"), interp[0], "VS")
    face = s.node("VertexInterpolator", 3, "PS")
    connect(s.node("PreSkinnedNormal", 4, "RGB"), face[0], "VS")
    s.args.update(sUV=s.uv(), sDye=interp, sFace=face)
    s.sample("sHand", "mineral", s.scale(s.uv(), "st*float2(.35,2.1)"))
    s.finish("""
float seed = sDye.b*59.;
float k = sDye.r;
float j = sDye.g;
float rim = smoothstep(.01,.08,min(sUV.x,1.-sUV.x));
col = lerp(lerp(float3(.051,.013,.008),float3(.17,.032,.011),k),
           lerp(float3(.006,.057,.044),float3(.039,.017,.041),k),step(.51,j));
if(j>.9) col = float3(.21,.125,.061);
float band = 1.-smoothstep(.006,.012,min(abs(abs(sUV.y-.51)-.376),abs(abs(sUV.y-.51)-.328)));
float title = step(.51,frac(sin((floor(sUV.y*68.)+seed)*13.97)*19542.71))
            * step(abs(sUV.y-.64),.122)*step(abs(sUV.x-.5),.33);
float foil = max(band,title*.78)*smoothstep(.06,.27,sHand.g);
col = lerp(col*(.65+k),float3(.72,.422,.106),foil)*(.74+.25*sin(sUV.x*3.14159))*(.18+.82*rim);
rough = .57-foil*.32;
metallic = .63*foil;
n.xy = float2((sUV.x-.5)*.44,0.)+(sHand.rg-.5)*.12;
col *= .82+.35*sHand.r;
if(abs(sFace.z)>.9 || abs(sFace.y)>.9) {
    col = lerp(col,float3(.52,.39,.23)*(.56+.44*k),rim);
    rough = .81;
    metallic = 0.;
    n = float3(0.,0.,1.);
}
""")


def costume():
    # Pattern UVs are in metres and the relief chart is baked per piece.
    # This keeps knots, grain and scratches in place on both hands when
    # switching between close-up, reflection and third-person views.
    for family, textile, scale, response, relief in (
        ("Nappa", "Leather", 1.64, 2.45, .89),
        ("Tailoring", "Wool", 3.65, 3.3, .46)
    ):
        s = Surface(family)
        uv = s.scale(s.uv(), f"st*{scale}+float2(.61,.27)")
        s.pbr(textile, uv)
        s.sample("sPores", SETS[textile]+"_arm", s.scale(uv,"st*float2(.93,3.8)"))
        s.args["sRelief"] = s.uv(1)
        s.finish(f"""
float cavity = 1.-saturate(sRelief.x);
col *= (.51+sColor.r*{response}+.15*sPores.g)*(1.-.64*cavity);
rough = clamp(rough+(sARM.g-.51)*.25+.14*(sPores.g-.5)+.15*cavity,.27,.87);
metallic = 0.;
n = float3(sNormal.xy*{relief},sNormal.z);
ao = sARM.r*(1.-cavity);
""")

    s = Surface("Enamel")
    uv = s.scale(s.uv(), "st*3.4+float2(.5,.4)")
    s.pbr("Alloy", uv)
    s.args["sRelief"] = s.uv(1)
    s.sample("sHair", "mineral", s.scale(uv,"st*float2(2.17,9.37)"))
    s.finish("""
float edge = sRelief.y*smoothstep(.15,.83,sHair.g);
float cavity = 1.-saturate(sRelief.x);
bool bright = metallic > .84;
col *= .72+4.9*sColor.r+.18*sHair.g;
col = lerp(col,max(col,float3(.34,.32,.28)),edge*.17)*(1.-.59*cavity);
rough = clamp(rough+.15*(sARM.g-.5)+(sHair.g-.5)*.084+.15*cavity-.06*edge,.155,.61);
n = float3((sNormal.xy*.12+(sHair.rg-.5)*.041)*(bright?.34:1.),1.);
ao = sARM.r*sRelief.x;
""")
    s = Surface("Oiled")
    uv = s.uv()
    s.args["sRelief"] = s.uv(1)
    s.sample("sKnot", "mineral", s.scale(uv,"st*float2(6.32,.93)"))
    s.sample("sHair", "mineral", s.scale(uv,"st*float2(25.3,1.43)"))
    s.finish("""
float grain = .43*sKnot.g+.57*sHair.r;
col *= (.46+1.12*grain)*(.4+.6*sRelief.x);
n = float3(.12*(grain-.5),.03*(sHair.g-.5),1.);
rough += .14*(grain-.5);
metallic = .025;
ao = sRelief.x;
""")


def solids():
    # Reinforcement has painted ribs in the vertex stream. Feeding its blank
    # base colour into the polished alloy shader made exposed rods shine white.
    s = Surface("PaintedMetal")
    s.args["sPaint"] = s.node("VertexColor", 1, "RGB")
    s.pbr("Alloy", s.uv())
    s.finish("""
col *= sPaint * (.64+sColor.r*3.2);
n = float3(.36*sNormal.xy,sNormal.z);
ao = sARM.r;
rough += .23*(sARM.g-.5);
""")
    s = Surface("Bent")
    s.args["sWear"] = s.node("VertexColor", 1, "RGB")
    s.pbr("Alloy", s.uv())
    s.finish("""
float wear = smoothstep(.03,.91,sWear.r);
col = lerp(col*(.34+dot(sColor,float3(2.916,6.912,.972))),float3(.39,.396,.351),wear);
col *= 1.-.72*sWear.g;
ao = sARM.r*(1.-.58*sWear.g);
n = float3(.26*sNormal.xy,sNormal.z);
rough += .24*(sARM.g-.5);
if(metallic>.7) {
    float x = (sWear.b-.5)*1.6;
    float rib = (1.-smoothstep(.035,.073,abs(frac(x/.157)-.5)))*(1.-smoothstep(.74,.76,abs(x)));
    col = lerp(col,float3(.008,.015,.015),rib);
    rough += .075*rib;
} else {
    metallic = lerp(metallic,.7,wear);
    rough = lerp(rough,.32,wear);
}
""")
    # Chips need fine aggregate at centimetre scale, not a metre-wide repeat
    # of the wall finish. Keep their rest chart local while they tumble.
    s = Surface("Gravel")
    p = s.local()
    s.sample("sStone", "concrete_wall_006_Diffuse", s.scale(p, "st*2.4"))
    s.sample("sGrain", "mineral", s.scale(p, "st*6.48"))
    s.finish("""
col *= clamp(.19+sStone.r*2.42+sGrain.g*.51,.32,1.66);
n = float3((sGrain.rg-.5)*.28,1.);
ao = .67+.28*sGrain.b;
rough = .78+.18*sGrain.r;
""")
    # Physical repeat length, albedo response and normal strength.
    for family, (span, strength, relief) in {
        "Aggregate": (2.3, 4.6, .72), "Stone": (4.8, 1.43, .31),
        "Granite": (3.63, 5.23, .71), "Alloy": (1.24, 10.8, .26),
        "Bath": (4.8, 1.66, .32), "Wool": (.58, 2.71, .72), "Leather": (.41, 2.56, .64),
    }.items():
        s = Surface(family)
        stone = family in ("Aggregate", "Stone", "Granite", "Bath")
        granite = family == "Granite"
        p = s.local(masonry=stone, granite=granite)
        s.pbr(family, p if granite else s.scale(p, f"st/{span}"))
        s.sample("sGrain", "mineral", s.scale(p, "st*12.82" if granite else "st*1.94" if stone else "st*.922"))
        s.finish(f"""
float luma = dot(sColor,float3(.27,.64,.09));
col *= (.34+luma*{strength})*(.77+.22*sGrain.r+.06*sGrain.g);
n = float3(sNormal.xy*{relief},sNormal.z);
ao = sARM.r;
rough += (sARM.g-.5)*.24 + (sGrain.b-.5)*.105;
metallic = max(metallic, sARM.b*.5);
""" + (s.fracture() if stone else ""))
    for family in ("Lobby", "Nero"):
        s = Surface(family)
        lobby = family == "Lobby"
        p = s.local(masonry=True)
        s.args["sPlan"] = p
        uv = s.scale(p, "st/6.6" if lobby else "st/4.3")
        for suffix in ("Color", "NormalGL", "Roughness", "Displacement"):
            s.sample("s" + suffix, MARBLE + "_" + suffix, uv)
        s.sample("sGrain", "mineral", s.scale(p, "st*.97"))
        s.sample("sRock", "verde", s.scale(p, "st*.157"))
        s.sample("sBuff", "mineral", s.scale(p, "float2(st.x+.11*st.y,st.y)*float2(4.3,.48)"))
        s.finish("""
ao = .48 + .52*sDisplacement.r;
rough = clamp(.085+.71*sRoughness.r+.037*(sGrain.g-.5),.084,.61);
""" + ("""
n = float3(.72*sNormalGL.xy,sNormalGL.z);
float worn = smoothstep(.48,.82,sBuff.b*.65+sGrain.g*.35);
rough = clamp(.064+.201*sRoughness.r+.061*worn+.31*(1.-sDisplacement.r),.065,.42);
n.xy += (sBuff.gr-.5)*.022;
metallic = .065;
float runner = 1.-smoothstep(.765,.78,abs(abs(sPlan.x)-2.4));
col = sColor*float3(.415,.705,.542)*1.32*(.89+.39*sGrain.g) + sRock*float3(.07,.112,.085);
col *= lerp(float3(.94,1.02,1.14),float3(.22,.26,.34),runner);
float edge = abs(abs(abs(sPlan.x)-2.4)-.77);
float inlay = 1.-smoothstep(.004,.012,edge);
col = lerp(col,float3(.216,.24,.212)*(.54+.83*sBuff.r),inlay);
metallic += .58*inlay;
""" if lobby else """
n = float3(1.35*sNormalGL.xy,sNormalGL.z);
float3 jade = lerp(float3(.39,.75,.49),float3(.92,1.15,.84),saturate(sRock.g*3.1));
col = sColor*jade*2.86*(.89+.39*sGrain.g);
""") + s.fracture())


def architecture():
    for family in ("Oak", "Archive", "Office"):
        s = Surface(family)
        p = s.local(masonry=family != "Oak")
        s.args["sPlan"] = p
        s.sample("sFine", "mineral", s.scale(p, "st*float2(6.7,.37)"))
        s.sample("sKnot", "mineral", s.scale(p, "st*float2(1.43,.101)"))
        if family != "Oak":
            mat = s.scale(p, "st*1.42")
            s.sample("sNap", "poly_wool_herringbone_nor_gl", mat)
            s.sample("sWeave", "poly_wool_herringbone_Diffuse", mat)
        s.finish("""
float2 fibres = sPlan + float2(.012*(sKnot.g-.5)+.004*(sFine.r-.5),.0);
float ring = sin(fibres.x*423.+1.78*sKnot.b);
#if PIXELSHADER
ring *= 1.-smoothstep(.002,.012,fwidth(fibres.x));
#endif
float grain = .48*sKnot.r+.56*sFine.g+.072*ring;
n = float3(.11*(sFine.g-.5)+.018*ring,.041*(sKnot.r-.5),1.);
""" + ("col *= .5+grain;" if family == "Oak" else """
float2 board = sPlan/float2(.184,2.56);
board.y += .372*floor(board.x);
float2 gap = min(frac(board),1.-frac(board))*float2(.184,2.56);
float join = 1.-smoothstep(.0,.003,min(gap.x,gap.y));
n.xy += sign(frac(board)-.5)*(1.-smoothstep(.0,.005,gap))*.19;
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
    n = float3(sNap.xy*.75,sNap.z);
    col *= .65+sWeave.r*1.68;
    float lace = abs(abs(sPlan.x)-1.226);
    if(lace<.016 || abs(lace-.086)<.012 || (lace<.075 && cos(sPlan.y*27.)+.9*sin(lace*80.)>.91))
        col = float3(.48,.239,.045);
}
""" if family == "Archive" else """
float hem = min(2.42-abs(sPlan.x),1.97-abs(frac(sPlan.y/6.4)-.5)*6.4);
if (hem>0. && abs(sPlan.y)<14.9) {
    col = lerp(float3(.029,.039,.043),float3(.092,.102,.107),smoothstep(.03,.065,hem))*(.42+.81*sFine.r+.31*sKnot.g);
    n = float3(sNap.xy*.74,sNap.z);
    col *= .69+sWeave.r*1.57;
    rough = .81;
}
""")) + s.fracture("sFine"))
    for family in ("Garden", "Club"):
        s = Surface(family)
        p = s.local(masonry=True)
        s.args["sPlan"] = p
        s.sample("sGrain", "mineral", s.scale(p, "st*.97"))
        if family == "Club":
            s.args["sClock"] = s.clock()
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
""") + s.fracture())


def character():
    # Keep the UV1 part mask and painted RGB weights of shaders/skin.gdshader.
    s = Surface("Character")
    uv = s.uv()
    s.args.update(sPart=s.uv(1), sVertex=s.node("VertexColor", 1, "RGB"))
    s.args.update(sFaceUV=uv, sView=s.node("CameraVectorWS", 1))
    s.sample("sAtlas", "portraits", uv)
    s.sample("sHero", "visitor_face", s.scale(uv, "st*float2(3.,2.)-float2(2.,0.)"))
    s.sample("sNoise", "mineral", s.scale(uv, "st*4."))
    s.pbr("Wool", s.scale(uv, "st*2.7"), "w")
    s.pbr("Leather", s.scale(uv, "st*1.14"), "h")
    s.finish("""
float part = round(sPart.x);
bool visitor = sFaceUV.x>2./3. && sFaceUV.y<.5;
float3 pigment = visitor ? sHero : sAtlas;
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
    float3 detail = visitor ? lerp(.5,sNoise,.4) : sNoise;
    float pore = detail.r-.5;
    col = lerp(sTint*(.82+.17*detail.g+.14*detail.b),pigment,sVertex.r)*sVertex.g;
    col *= .89+.14*pore;
    n.xy = (detail.rg-.5)*.092;
    rough = (visitor ? .595 : .54)+.085*pore-.12*sVertex.b;
    if(visitor) col=lerp(col,dot(col,float3(.30,.59,.11)).xxx,.09);
} else if(part==8.) {
    col = pigment*sVertex.r;
    rough = .36;
} else if(part==15.) {
    col = lerp(float3(.016,.022,.026),float3(.002,.003,.004),sVertex.r);
    metallic = .24;
    rough = .125;
    float3 ray = reflect(-sView,normalize(Parameters.TangentToWorld[2]));
    float sky = smoothstep(-.16,.5,ray.z);
    float band = 1.-smoothstep(.033,.077,abs(ray.z-.36));
    float2 lateral = ray.xy*rsqrt(max(.0001,dot(ray.xy,ray.xy)));
    float diagonal = lateral.x*lateral.y;
    float window = pow(saturate(1.-8.*diagonal*diagonal),4.);
    col += float3(.07,.091,.103)*(sky+band*(.26+window*1.35));
} else if(part==14.) {
    float3 strand = sHero/(1.+sHero*3.);
    col = lerp(strand*(.18+sVertex.r*.48)+float3(.003,.002,.0017),sTint*.39,sVertex.g);
    rough = .64;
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


def caustics():
    # Project over the vaults and the pool floor using a continuous world
    # chart. Individual light cones and shadows clip the moving filaments.
    s = Surface("Caustics")
    configure(s.material, material_domain=ue.MaterialDomain.MD_LIGHT_FUNCTION)
    mask, _ = s.custom("Refracted light", 1, """
float2 p = float2(pos.y+pos.z*.78,-pos.x+pos.z*.59)*.01;
float2 q = p*3.27;
q += float2(sin(q.y*.91+t*.54)+.31*cos(q.x*1.83-t*.43),
            sin(q.x*.74-t*.67)+.43*sin(q.y*1.57+t*.33));
float2 f = q+.76*float2(cos(q.y*1.54+t*.67),sin(q.x*1.64-t*.4));
float3 w = sin(float3(f.x,f.y,.73*f.x-.78*f.y)+float3(t*.37,-t*.54,.76*t));
float d = min(abs(w.x-w.y),min(abs(w.x-w.z),abs(w.y-w.z)));
float focus = .53*exp(-d*13.)+.47*exp(-d*4.8);
return (.24+.76*focus)*float3(1.,1.,1.);
""", {"pos": s.node("WorldPosition", 3, "XYZ"), "t": s.clock()}, {})
    if not LIB.connect_material_property(mask, "", PROP.MP_EMISSIVE_COLOR):
        raise RuntimeError("Missing caustic light function")
    save(s.material)


def transoms():
    # Project the two window patterns from hall.gd into the light cone,
    # including fog and receivers that move or break during play.
    for family, bars in (
        ("Mullions", """
transmission *= lerp(.18, 1., smoothstep(.009, .058, p.x));
transmission *= lerp(.27, 1., smoothstep(.007, .062, abs(p.y-.284)));
"""),
        ("Louvers", """
transmission *= lerp(.25, 1., smoothstep(.04, .87, abs(sin(p.x*23.56))));
"""),
    ):
        name = "M_" + family
        path = DEST + "/" + name
        if ASSETS.does_asset_exist(path):
            material = ASSETS.load_asset(path)
            LIB.delete_all_material_expressions(material)
        else:
            material = TOOLS.create_asset(name, DEST, ue.Material, ue.MaterialFactoryNew())
        configure(material, material_domain=ue.MaterialDomain.MD_LIGHT_FUNCTION)
        uv = LIB.create_material_expression(material, ue.MaterialExpressionTextureCoordinate, -640, 0)
        mask = LIB.create_material_expression(material, ue.MaterialExpressionCustom, -360, 0)
        configure(mask, description=family, inputs=[], output_type=TYPE.CMOT_FLOAT1, code="""
float2 p = abs(windowUV*2. - 1.);
float transmission = (1.-smoothstep(.59,.93,p.x))*(1.-smoothstep(.67,.96,p.y));
""" + bars + "return transmission;")
        LIB.add_custom_input(mask, "windowUV")
        connect((uv, ""), mask, "windowUV")
        if not LIB.connect_material_property(mask, "", PROP.MP_EMISSIVE_COLOR):
            raise RuntimeError(f"Failed to bind {family}")
        save(material)


def contact_prints():
    for family in ("Spatter", "Pool"):
        s = Surface(family)
        configure(s.material, material_domain=ue.MaterialDomain.MD_DEFERRED_DECAL,
                  blend_mode=ue.BlendMode.BLEND_TRANSLUCENT)
        code = """
float2 p = uv * 2. - 1.;
float a = atan2(p.y,p.x);
float r = length(p);
float edge = r + .042*sin(a*7.) + .037*sin(a*11.) + .024*cos(a*19.);
"""
        if family == "Pool":
            code += "return .95*(1.-smoothstep(.72,.76,edge));"
        else:
            code += """
float coverage = 1.-smoothstep(.11,.18,edge);
[unroll] for (int i=0; i<3; ++i) {
    float2 q = p*(8.+i*11.)+i*7.3;
    float2 cell = floor(q);
    float3 h = frac(float3(cell.xyx)*float3(.1031,.103,.0973));
    h += dot(h,h.yxz+33.33);
    h = frac((h.xxy+h.yzz)*h.zyx);
    float radius = (.17+.33*h.z)*(1.-smoothstep(.04,1.,r));
    float d = length(frac(q)-.5-(h.xy-.5)*.49);
    coverage = max(coverage,1.-smoothstep(radius*.64,radius+.015,d));
}
return .94*coverage*(1.-smoothstep(.75,.99,r));
"""
        mask, _ = s.node("Custom", 1, description=family, inputs=[], code=code, output_type=TYPE.CMOT_FLOAT1)
        LIB.add_custom_input(mask, "uv")
        connect(s.node("TextureCoordinate", 2), mask, "uv")
        tint, _ = s.node("Constant3Vector", 1, constant=ue.LinearColor(.061, .0017, .004, 1))
        if not (LIB.connect_material_property(mask, "", PROP.MP_OPACITY)
                and LIB.connect_material_property(tint, "", PROP.MP_BASE_COLOR)):
            raise RuntimeError(f"Failed to bind {family}")
        save(s.material)


contact_prints()
caustics()
transoms()
standard_surfaces()
costume()
solids()
architecture()
character()
ue.log(f"Generated Uninsurable materials in {DEST}, with {len(MAPS)} shared texture maps.")
