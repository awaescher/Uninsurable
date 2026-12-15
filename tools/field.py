"""Additional costume meshes for the still-field and two original game props.
Uses the shared material library and export helpers from models.py."""
def palm():
    reset()
    # Sleeve stays in first person. Only Palm follows the photo avatar.
    pat=Pattern()
    sleeve(pat,(-176,324,-545),(-10,43,-108))
    pat.build()
    sleeve_parts=objects.copy()
    objects.clear()
    # Let the heel of the hand narrow into the cuff. The knuckle ridge
    # rolls toward the little finger, with a shallower arch at the index.
    def arch(t,a):
        return soft_folds(t,a) - 6.8*sin(a)*cos(a)*t**2
    shape=Last([(-11,46,-128,29,39),(-8,37,-100,31,43),(-6,24,-79,31,43),
                (-4,15,-53,30,50),(-2,10,-31,29,55),(-1,7,-11,25,57),
                (0,4,3,23,59),(0,1,13,19,53),(1,-1,22,10,46),
                (1,-3,26,4,39)],(0,1,0),.88,arch)
    shape.close(pat,hide,36)
    back_panel(pat,shape,True)

    def phalanges(path,width,front=(0,1,0)):
        # Loft a slightly squared fingernail bed over the rounded pad. The
        # distal pad rotates into the palm and wraps over the end seam.
        a,b,c,d=map(Vector,path)
        tip=(d-c).normalized()
        end=d-tip*(width*.81)
        sections=[
            (a.lerp(b,-.29),.43,.58),(a.lerp(b,-.14),1.02,1.10),
            (a,1.16,1.07),(a.lerp(b,.23),1.01,.98),(a.lerp(b,.61),.92,.93),
            (a.lerp(b,.86),.92,.93),(b,1.04,1.01),
            (b.lerp(c,.22),.94,.97),(b.lerp(c,.61),.80,.84),
            (b.lerp(c,.86),.82,.85),(c,.91,.89),
            (c.lerp(end,.48),.82,.83),(end,.76,.80),
            (end.lerp(d,.55),.64,.72),(end.lerp(d,.88),.35,.49),
            (d,.06,.12)]
        pad=Last([(*p,width*h,width*w) for p,h,w in sections],front,.88)
        def nearest(joint):
            return min(zip(pad.lengths,pad.frames),key=lambda f:(f[1][0]-joint).length)[0]
        bend,nail=nearest(b),nearest(c)
        def crease(t,q):
            # Two irregular folds following the bent joints, a shallower
            # crease near the nail. Keep the fingertip clean.
            y=t-bend+.014*cos(2*q-.3)
            z=t-nail+.016*sin(2*q+.6)
            return (1.08*math.exp(-237*y*y)*cos(y*88)
                    +.81*math.exp(-349*z*z)*cos(z*93))*cos(q)**2
        pad.ripple=crease
        pad.close(pat,hide,20)
        for sign in (-1,1):
            pat.cord([pad.at(.33+.56*j/22,sign*(1.05+.06*cos(.49*j)),-.24)
                      for j in range(23)],.49,gusset)

    # Joint positions are authored separately for each digit. The index
    # leads while the other fingertips relax into a curved fan.
    for path,width in [
            ([(-43,-3,-6),(-65,-7,37),(-78,-17,58),(-88,-31,78)],11.9),
            ([(-16,3,4),(-30,-1,57),(-38,-10,90),(-44,-22,111)],13.9),
            ([(13,6,9),(10,4,65),(8,-4,101),(7,-17,127)],14.5),
            ([(42,5,7),(54,2,58),(61,-5,89),(65,-14,111)],13.5)]:
        x,y,z=path[0]
        knuckle=Last([(x*.82,8,-20,11,width*.81),(x*.95,y+6,z,15,width*1.01),
                      (x,y+4,z+10,15,width),
                      (*Vector(path[0]).lerp(Vector(path[1]),.49),12,width*.87)],
                     (0,1,0),.95)
        knuckle.close(pat,hide,20)
        phalanges(path,width)

    # A saddle fills the web between thumb and index and meets the heel
    # of the hand. Turn the thumb pad in toward the opposing fingers.
    saddle=Last([(32,2,-69,14,16),(43,-3,-48,23,24),(53,-9,-30,22,23),
                 (58,-11,-17,18,20),(59,-12,-6,12,13),
                 (55,-11,4,10,8),(49,-9,12,6,5)],(0,1,0),.90,soft_folds)
    saddle.close(pat,hide,24)
    phalanges([(39,-5,-55),(67,-17,-22),(92,-32,-1),(108,-50,21)],
              17.1,(0,1,.75))
    pat.build()
    for obj in objects+sleeve_parts:
        obj.location.x*=-1
        obj.location.y*=-1
        obj.rotation_euler.z+=pi
    batch("Palm")
    objects.extend(sleeve_parts)
    batch("Sleeve")
    export("palm")


def classic(k):
    # Decorative skins, with one movable group on the long prop.
    warm=mat("walnutAmber","975034",.34,.04)
    iron=mat("blued","2f383e",.21,.67)
    satin=mat("pewter","909da2",.24,.79)
    dot=mat("pearl","eab478",.33,.16,.68)
    length=.988 if k==7 else .428
    datum=.078 if k==7 else .092
    main_glove(k)
    cloth([(0,-.041,-.137,.039,.045),(0,-.059,-.069,.037,.052),(0,-.084,-.014,.038,.059)],walnut if k==7 else black)
    if k==7:
        contour([(23,31,-26,21,12,8),(2,45,-45,47,17,13),
                 (-54,46,-53,49,14,9),(-243,46,-53,49,14,9),
                 (-275,34,-39,40,9,7)],iron,3.8)
        contour([(62,38,-57,-11,8,7),(28,43,-65,8,16,6),
                 (2,44,-67,16,10,8),(-69,38,-52,-12,9,6)],oiled,5)
        for t in (0,6):
            contour([(27-t,43,-64,10,14,7),(24-t,44,-64,11,14,7)],ink if t else patina,1)
        for side in (-1,1):
            escutcheon(side,46,-139,1,160,50,ink,iron)
            for i in range(3):
                relief('side',side*47,side*47.8,[(-147+11*i,-12),(-118+11*i,11),
                       (-111+11*i,11),(-141+11*i,-12)],satin,.16)
        for s in (-1,1):
            for i in range(2):
                rod((s*.044,-.066-i*.136,-.004),(s*.047,-.066-i*.136,-.004),.006,satin,n=22)
        rod((0,-.15,-.034),(0,-.814,-.034),.024,titan,n=40)
        batch("Housing")
        support(k,length,.09,.11)
        for j in range(17):
            t=j/16
            y=-.257-j*.014
            rad=.039+.009*math.sin(pi*t)**.6
            rod((0,y,-.044),(0,y-.014,-.044),rad,warm,n=44)
            rod((0,y-.002,-.044),(0,y-.011,-.044),rad+.0019,oiled,n=44)
            if j in (0,16):
                rod((0,y,-.044),(0,y-.012,-.044),rad+.002,iron,n=44)
        batch("Slider")
        rod((0,-.174,.025),(0,-length,.025),.029,iron,.024,n=56)
        for y in [-.283,-.77,-.812,-.964]:
            rod((0,y,.025),(0,y-.009,.025),.0295,black,n=44)
        box((0,-.558,.055),(.018,.83,.008),iron,.002)
        for j in range(24):
            box((0,-.21-.032*j,.057),(.016,.0016,.004),black,.0004)
        relief("back",61,64,[(-21,-47),(21,-47),(26,-31),(15,-20),(-15,-20),(-26,-31)],walnut,.8)
        signet(64,-34,8,brass)
        spine(-9,-225,49,22,ink,iron)
        relief("top",50,52,[(-9,-10),(9,-10),(6,-70),(-6,-70)],black)
        for j in range(7):
            y=-15-j*6
            relief("top",51,53,[(-7,y),(7,y),(7,y-2),(-7,y-2)],titan)
    else:
        contour([(12,31,-38,3,7,9),(-40,44,-54,8,9,10),
                 (-176,44,-54,8,9,10),(-346,36,-44,7,7,6),
                 (-366,31,-32,7,5,6)],satin,3.8)
        for s in (-1,1):
            escutcheon(s,44,-109,-22,114,30,ink,satin)
            for j in range(3):
                relief('side',45*s,46*s,[(-101-j*10,-29),(-105-j*10,-29),
                       (-108-j*10,-15),(-104-j*10,-15)],iron)
        batch("Housing")
        contour([(16,38,2,57,15,7),(5,49,-2,69,18,8),(-91,49,-2,69,18,8),
                 (-114,44,2,69,17,7),(-353,44,2,69,17,7),
                 (-393,41,4,66,21,7),(-428,31,9,59,15,6)],chrome,2)
        contour([(21,20,7,56,8,4),(12,23,4,63,9,6)],satin,1.8)
        coin(0,21,32,14,satin,iron)
        for s in (-1,1):
            for j in range(5):
                v=15+6*j
                relief('back',14,17,[(s*24,v),(s*34,v+2),(s*33,v+4),(s*24,v+2)],iron,.29)
        for s in (-1,1):
            reed(s,49,-11,28,8,32,10,iron,-11)
            escutcheon(s,44,-228,29,199,31,satin,iron)
            for j in range(4):
                y=-347-j*12
                relief('top',57,69,[(s*12,y),(s*19,y),(s*19,y-5),(s*12,y-5)],iron)
        contour([(-12,21,64,76,6,3),(-108,21,64,76,6,3),
                 (-346,14,64,76,6,3),(-379,11,59,70,4,2)],satin,2)
        spine(-42,-324,76,10,chrome,iron)
    for s in (-1,1):
        box((s*.017,-.024,datum-.011),(.012,.036,.022),black,.003)
        box((s*.017,-.005,datum-.004),(.004,.002,.003),dot,.0004)
    box((0,-length*.953,datum-.02),(.009,.022,.040),black,.002)
    bulb((0,-length*.953+.011,datum-.003),(.003,.003,.003),dot,detail=16)
    for name,y in [('AimPlane',-.005),('AimTip',-length*.953)]:
        guide=bpy.data.objects.new(name,None)
        bpy.context.collection.objects.link(guide)
        guide.location=(0,y,datum)
    batch("Shroud")
    export("arc"+str(k))
    if k==6:
        mirror_view("arc"+str(k)+"_left")
