shader_type fog;
#include "res://shaders/chalk_noise.gdshaderinc"

uniform float age=0.;
uniform float amount=0.;
uniform float low_roll=0.;
uniform float variation=0.;

void fog(){
    // The lobes share world-space billows. Air is advected up and away
    // from each contact instead of stretching noise with the bounding box.
    vec3 unit=UVW*2.-1.;
    vec3 p=WORLD_POSITION-OBJECT_POSITION;
    vec3 q=WORLD_POSITION*.81+vec3(variation,-age*.54,variation*.21);
    q.xz-=p.xz*(.52+.22*low_roll)*(1.-exp(-age*1.47));
    q.y+=dot(unit.xz,unit.xz)*1.26;
    float eddy=chalk(q*.97+vec3(0.,0.,age*.18));
    float clumps=chalk(q*2.33+vec3(eddy*1.6,-age*.36,eddy));
    float grit=chalk(q*5.82+vec3(.31*age,clumps,-age*.42));
    float swirls=eddy*.52+clumps*.32+grit*.16;
    float rim=1.-smoothstep(.31,1.,length(unit)+(.5-swirls)*.78);
    float pockets=smoothstep(.39,.67,swirls);
    float floor_fade=smoothstep(-.17,.04,WORLD_POSITION.y);
    DENSITY=amount*rim*(.014+pockets*1.33)*floor_fade;
    ALBEDO=mix(vec3(.24,.23,.22),vec3(.9,.86,.78),clamp(.54+unit.y*.52+grit*.19,0.,1.));
    EMISSION=vec3(.022,.021,.018)*(.35+clumps*.58+unit.y*.29);
}
