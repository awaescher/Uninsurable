"""First person stage props for Uninsurable. Imported by models.py."""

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
    y=cy*1000
    x=width*500
    h=height*500
    z=z*1000
    contour([(y+span*t,x*w,z-h*b,z+h*a,x*.2,x*.32) for t,w,a,b in
             [(500,.71,.75,.66),(452,.84,.97,.94),(351,1,1,1),
              (-349,1,1,1),(-482,.89,.97,.88),(-500,.78,.85,.67)]],oiled,3.2)
    for side in (-1,1):
        for j in range(2):
            v=z-h*.48+j*4
            relief('side',side*(x-.3),side*(x+.48),[(y-span*282,v),(y-span*192,v+2),
                   (y+span*208,v+2),(y+span*258,v)],walnut,.13)


def flourish(z,x,y,metal):
    # Tapered laurel leaves in relief. Draw the curve on a shallow inset.
    for s in (-1,1):
        for i in range(10):
            a=y-10*i
            b=x+5*sin(pi*i/10)
            relief("top",z-.4,z+.88,[(s*b,a),(s*(b+5),a-2),(s*(b+9),a-10),
                   (s*(b+2),a-7)],metal,.21)


def donner():
    red=mat('vermilion','fa271b',.29)
    gold=mat('gold','f7bd4c',.23,.54)
    blue=mat('blued','394258',.2,.73)
    lacquer(.012,.099,.074,.205,-.054)
    contour([(13,41,-33,17,10,13),(4,61,-42,27,11,16),(-42,66,-44,27,10,16),
             (-134,66,-44,27,10,16),(-161,55,-38,21,9,9)],titan,3.8)
    contour([(1,45,19,32,4,3),(-23,52,19,32,4,3),(-133,52,19,32,4,3),
             (-150,46,19,32,4,3)],blue,1.7)
    flourish(32,18,-22,brass)
    for s in (-1,1):
        escutcheon(s,66,-84,-6,86,40,brass,blue)
        relief("top",31.6,33,[(s*44,-8),(s*47,-11),(s*47,-128),(s*44,-145)],patina,.3)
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
    contour([(8,34,-22,14,7,9),(-14,46,-16,27,10,5),(-144,46,-17,27,10,5),
             (-253,46,-17,27,10,5),(-299,31,-8,24,7,6)],iron_blue,3)
    coin(0,8,-2,10,ink,patina)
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
    contour([(-54,24,43,69,7,6),(-76,34,48,74,8,6),(-218,34,48,74,8,6),
             (-233,29,46,69,6,4)],ceramic,1.8)
    spine(-78,-214,74,22,black,iron_blue)
    flourish(75.6,2,-86,brass)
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
    # The moving pose uses the same sewn patterns as the raised hand.
    pat=Pattern()
    sleeve(pat,(520,180,-190),(171,14,52))
    shape=Last([(184,16,48,36,39),(149,11,56,39,45),(115,4,60,35,52),
                (91,-10,57,31,55),(68,-18,49,22,49)],(0,1,1),.85,soft_folds)
    shape.close(pat,hide,28)
    back_panel(pat,shape)
    for i in range(4):
        x=37+i*22
        y=10*i
        digit(pat,[(x+20,-21,60),(x+2,-40,58),(x-13,-56,51),
                   (x-28,-66,32),(x-37,-66,12+y),(x-39,-60,-5+y),
                   (x-40,-49,-11+y),(x-38,-44,-12+y)],13-.6*i,(0,0,1))
    digit(pat,[(115,23,50),(86,29,45),(73,33,35),(61,37,25),
               (52,39,8),(40,40,2),(22,40,2),(16,40,6)],16,(0,1,0),True)
    pat.build()
    batch("LoadingGlove")
