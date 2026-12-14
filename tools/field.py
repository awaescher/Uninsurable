"""Additional costume meshes for the still-field and two original game props.
Uses the shared material library and export helpers from models.py."""
def palm():
    reset()
    # Keep the sleeve separate so the third-person skeleton can carry
    # the open glove on its own forearm.
    sleeve((-.176,.324,-.545),(-.012,.045,-.104))
    sleeve_parts=objects.copy()
    objects.clear()
    cloth([(-.012,.04,-.118,.052,.04),(-.006,.032,-.084,.055,.038),
           (0,.014,-.044,.067,.034),(0,.006,.003,.067,.028),
           (.002,.001,.031,.061,.024),(.003,.001,.041,.046,.017)],leather,40,.023)
    for i,(x,reach,dx) in enumerate([(-.046,.089,-.035),(-.017,.112,-.013),(.016,.123,.011),(.047,.112,.032)]):
        base=.012 if i==0 else .023
        route=[(x+dx*t,-.003-.025*t*t+.004*sin(t*pi),base+t*reach) for t in (0.,.16,.33,.41,.62,.72,.92,1.)]
        finger(route,[.0135,.0153,.0159,.0147][i])
        bulb((x,.023,base),(.015,.012,.019),fabric,detail=18)
        sweep([(x*.56,.064,-.096),(x*.77,.048,-.054),(x,.034,base)],[.005,.009,.006],fabric,.57,.036,10)
        for t in (.39,.73):
            px=x+dx*t
            for j in [-1,1]:
                rod((px-.009,.011-.025*t*t,base+t*reach+j*.002),(px+.01,.011-.025*t*t,base+t*reach+j*.002),.00086,trim,n=8)
    bulb((.053,-.009,-.037),(.034,.031,.048),leather,(0,.4,0),24)
    finger([(.042,-.011,-.067),(.062,-.018,-.044),(.082,-.029,-.028),(.094,-.033,-.016),
            (.11,-.04,-.005),(.115,-.046,.004),(.124,-.054,.015),(.125,-.057,.023)],.019)
    for side in (-1,1):
        for j in range(10):
            z=-.08+j*.008
            x=side*(.041+.015*j/10.)
            rod((x,.057-.003*j,z),(x,.055-.003*j,z+.005),.00082,trim,n=7)
    for j in range(3):
        box((-.006,.069,-.091+.007*j),(.077-j*.006,.004,.004),titan if j!=1 else brass,.001)
    # Right hand, thumb inwards and curled fingertips pointing away
    # from the eye. Turn the assembled parts about the upright axis.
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
    main_glove()
    cloth([(0,-.041,-.137,.039,.045),(0,-.059,-.069,.037,.052),(0,-.084,-.014,.038,.059)],walnut if k==7 else black)
    if k==7:
        box((0,-.121,-.003),(.091,.292,.106),iron,.021)
        box((0,-.031,-.032),(.088,.169,.065),walnut,.016,(-.19,0,0))
        for s in (-1,1):
            box((.045*s,-.133,.008),(.004,.189,.044),black,.002)
            for i in range(2):
                rod((s*.044,-.066-i*.136,-.004),(s*.047,-.066-i*.136,-.004),.006,satin,n=22)
        rod((0,-.15,-.034),(0,-.814,-.034),.024,titan,n=40)
        batch("Housing")
        support(k,length,.09,.11)
        rod((0,-.253,-.044),(0,-.499,-.044),.046,walnut,n=44)
        for j in range(21):
            y=-.257-j*.01165
            rod((0,y,-.044),(0,y-.0076,-.044),.0485,warm if j%4 else walnut,n=40)
        batch("Slider")
        rod((0,-.174,.025),(0,-length,.025),.029,iron,.024,n=56)
        for y in [-.283,-.77,-.812,-.964]:
            rod((0,y,.025),(0,y-.009,.025),.0295,black,n=44)
        box((0,-.558,.055),(.018,.83,.008),iron,.002)
        for j in range(24):
            box((0,-.21-.032*j,.057),(.016,.0016,.004),black,.0004)
        box((0,-.128,.048),(.046,.228,.014),titan,.004)
    else:
        box((0,-.182,-.023),(.087,.36,.065),chrome,.009)
        for s in (-1,1):
            box((s*.044,-.177,-.019),(.006,.312,.019),satin,.002)
            for j in range(3):
                rod((s*.044,-.056-.114*j,-.021),(s*.05,-.056-.114*j,-.021),.004,black,n=22)
        batch("Housing")
        # Broad planar facets and a narrow polished ridge give Adler a
        # recognisable highlight even under the green lights.
        for s in (-1,1):
            box((s*.036,-.207,.034),(.028,.418,.058),chrome,.005,(0,-s*.36,0))
            box((s*.039,-.365,.029),(.009,.117,.034),satin,.003)
            for j in range(11):
                box((s*.048,-.013-j*.008,.028),(.005,.003,.039),iron,.001,(-.31,0,0))
        box((0,-.208,.037),(.067,.443,.071),chrome,.012)
        box((0,-.234,.073),(.041,.363,.006),satin,.002)
        box((0,-.051,.039),(.098,.123,.062),chrome,.013)
        box((0,.009,.033),(.049,.016,.045),iron,.005)
        box((0,.023,.042),(.021,.017,.041),black,.005,(-.25,0,0))
        for j in range(5):box((0,.035,.034+.004*j),(.018,.003,.001),satin,.0003)
        for j in range(6):box((0,-.143-j*.042,.075),(.045,.009,.004),black,.0007)
    for s in (-1,1):
        box((s*.017,-.024,datum-.011),(.012,.036,.022),black,.003)
        box((s*.017,-.005,datum-.004),(.004,.002,.003),dot,.0004)
    box((0,-length*.953,datum-.013),(.009,.022,.026),black,.002)
    bulb((0,-length*.953+.011,datum-.003),(.003,.003,.003),dot,detail=16)
    for name,y in [('AimPlane',-.005),('AimTip',-length*.953)]:
        guide=bpy.data.objects.new(name,None)
        bpy.context.collection.objects.link(guide)
        guide.location=(0,y,datum)
    batch("Shroud")
    export("arc"+str(k))
    if k==6:
        for obj in bpy.context.scene.objects:
            if obj.type=='MESH':
                for vert in obj.data.vertices:vert.co.x*=-1
                obj.data.flip_normals()
        export('arc6_left')
