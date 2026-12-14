"""First person stage props for Lunacy Lobby. Imported by models.py."""

def markers(height,front):
    for name,y in [('AimPlane',-.024),('AimTip',front)]:
        obj=bpy.data.objects.new(name,None)
        bpy.context.collection.objects.link(obj)
        obj.location=(0,y,height)

def inlay(x,y,z,radius,material):
    bpy.ops.mesh.primitive_torus_add(major_radius=radius,minor_radius=.0019,
        major_segments=40,minor_segments=8,location=(x,y,z),rotation=(pi/2,0,0))
    finish_obj=bpy.context.object
    finish(finish_obj,material)

def lacquer(cy,width,height,span,z):
    wood=mat('rosewood','8d4324',.32)
    grain=mat('stripe','582916',.38)
    box((0,cy,z),(width,span,height),wood,.017)
    for s in (-1,1):
        for j in range(7):
            box((s*width*.499,cy,z+(j-3)*.004),(.001,span*(.57+j*.028),.0014),grain,.0004,(.017*sin(j),0,0))
        for j in range(12):
            box((s*(.026+.001*sin(j)),cy-span*.32+j*.009,z+height*.497),(.008,.002,.001),grain,.0003,(0,0,s*.45))

def donner():
    red=mat('vermilion','fa271b',.29)
    gold=mat('gold','f7bd4c',.23,.54)
    blue=mat('blued','394258',.2,.73)
    lacquer(.012,.099,.074,.205,-.054)
    box((0,-.078,-.007),(.132,.169,.069),titan,.02)
    box((0,-.076,.023),(.12,.153,.018),blue,.008)
    for s in (-1,1):
        box((s*.062,-.074,.003),(.011,.14,.037),brass,.005)
        box((s*.048,-.073,.033),(.002,.124,.002),gold,.0006)
        for i in range(6):
            box((s*(.019+i*.003),-.026-i*.013,.033),(.014,.002,.002),brass,.0006,(0,0,s*.59))
        rod((s*.064,-.127,-.014),(s*.071,-.127,-.014),.012,edge,n=32)
        rod((s*.071,-.127,-.014),(s*.072,-.127,-.014),.006,gold,n=24)
    box((0,-.056,.035),(.021,.071,.009),edge,.004)
    for j in range(7):box((0,-.029-.005*j,.04),(.017,.002,.002),black,.0004)
    batch("Housing")
    lacquer(-.38,.099,.06,.306,-.044)
    for s in (-1,1):
        x=s*.032
        rod((x,-.154,.021),(x,-.744,.021),.0315,blue,.026,n=48)
        for y in [-.159,-.173,-.208,-.527,-.733]:
            rod((x,y,.021),(x,y-.005,.021),.032 if y>-.4 else .028,edge,n=48)
        rod((x,-.151,.021),(x,-.155,.021),.026,black,n=48)
        inlay(x,-.151,.021,.027,plate)
    box((0,-.448,.044),(.014,.586,.013),black,.002)
    for j in range(60):box((0,-.167-.0095*j,.051),(.012,.002,.001),titan,.0002)
    bulb((0,-.712,.054),(.004,.006,.004),orange)
    batch('Shroud')
    for s,name in [(-1,'RedLeft'),(1,'RedRight')]:
        x=s*.032
        rod((x,-.151,.021),(x,-.257,.021),.023,red,n=36)
        for j in range(5):inlay(x,-.187-j*.012,.021,.0226,red)
        rod((x,-.147,.021),(x,-.17,.021),.024,gold,n=36)
        inlay(x,-.146,.021,.022,gold)
        inlay(x,-.146,.021,.009,brass)
        rod((x,-.144,.021),(x,-.147,.021),.006,plate,n=24)
        batch(name)
    markers(.058,-.712)
    main_glove()
    support(3,.62,.094,.1)
    reload_glove()
    export('arc3')

def kurier():
    gold=mat('satinGold','ffc261',.27,.55)
    copper=mat('copper','ed7f3b',.25,.48)
    lacquer(-.047,.098,.09,.234,-.048)
    lacquer(-.346,.105,.082,.496,-.031)
    box((0,-.152,.008),(.09,.29,.037),black,.012)
    for s in [-1,1]:
        box((s*.044,-.139,.032),(.015,.243,.059),titan,.006)
        box((s*.044,-.124,.062),(.009,.186,.004),plate,.001)
        box((s*.032,-.037,.067),(.017,.047,.044),black,.005)
        box((s*.027,-.015,.083),(.005,.003,.006),mint,.0006)
        for j in range(5):
            box((s*.053,-.043-j*.023,.029),(.003,.012,.014),brass,.001)
    rod((0,-.239,.027),(0,-.698,.027),.025,ceramic,.019,n=36)
    for y in [-.265,-.511,-.57,-.651]:
        box((0,y,.001),(.109 if y>-.6 else .051,.021,.111 if y>-.6 else .051),titan,.009)
        box((0,y,.057 if y>-.6 else .028),(.034,.009,.003),brass,.001)
    box((0,-.658,.06),(.009,.022,.053),black,.002)
    box((0,-.658,.086),(.005,.024,.006),mint,.001)
    batch('Housing')
    box((0,-.144,.062),(.067,.177,.024),ceramic,.007)
    for j in range(9):box((0,-.082-j*.014,.075),(.035,.005,.003),edge,.001)
    rod((-.046,-.186,.041),(-.079,-.186,.057),.008,plate,n=16)
    bulb((-.08,-.186,.057),(.015,.018,.014),titan)
    batch('Shroud')
    for s in [-1,1]:
        box((s*.033,-.124,.006),(.005,.057,.048),edge,.002)
        for j in range(4):box((s*.036,-.104-j*.014,.005),(.003,.005,.039),black,.001)
    box((0,-.085,-.033),(.068,.005,.015),titan,.003)
    for s in [-1,1]:
        box((s*.032,-.085,.003),(.006,.005,.076),plate,.001)
    box((0,-.122,-.036),(.068,.078,.006),black,.002)
    batch("Carrier")
    for j in range(5):
        x=.014 if j%2 else -.014
        z=-.019+j*.016
        rod((x,-.09,z),(x,-.181,z),.014,gold,n=32)
        rod((x,-.179,z),(x,-.198,z),.014,brass,.010,n=32)
        rod((x,-.198,z),(x,-.228,z),.01,copper,.003,n=32)
        inlay(x,-.093,z,.013,brass)
        inlay(x,-.089,z,.010,copper)
        rod((x,-.087,z),(x,-.089,z),.004,plate,n=20)
        batch('Token'+str(j))
    markers(.089,-.658)
    main_glove()
    support(10,.691,.08,.092)
    reload_glove()
    export('arc10')

def reload_glove():
    # A left-hand pinch pose about a shared contact point. Coordinates
    # here follow the runtime pose so the glove can track either insert.
    def pts(path):
        return [(x,-z,y) for x,y,z in path]
    sleeve(*pts([(.52,-.19,-.18),(.171,.052,-.014)]))
    sweep(pts([(.179,.05,-.015),(.121,.06,-.008),(.09,.058,.012),(.064,.046,.017)]),
          [.054,.063,.056,.046],leather,.82,.055,28)
    for i in range(4):
        x=.037+i*.022
        y=.01*i
        finger(pts([(x+.02,.06,.021),(x+.002,.058,.04),(x-.013,.051,.056),
                (x-.028,.032,.066),(x-.037,.012+y,.066),(x-.039,-.005+y,.06),
                (x-.04,-.011+y,.049),(x-.038,-.012+y,.044)]),.013-.0006*i)
    finger(pts([(.115,.05,-.023),(.086,.045,-.029),(.073,.035,-.033),(.061,.025,-.037),
                (.052,.008,-.039),(.04,.002,-.04),(.022,.002,-.04),(.016,.006,-.04)]),.016)
    for i in range(3):
        sweep(pts([(.155,.077,-.033+i*.02),(.11,.104,-.03+i*.021),(.074,.096,-.017+i*.019)]),
              [.004,.009,.006],fabric,.54,.04,14)
    batch("LoadingGlove")
