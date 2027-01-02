"""The arms, shields, headgear and jewels of 1.3, shaped in code with the tools of build_people.py.
python build_gear.py <outfits folder> <out folder>       JUST=name,name for a few of them; ONLY=things|worn
Weapons: grip at the origin, blade along +Z, edge towards -Y. A punch dagger points along -Y, out of the knuckles.
Worn things: one mesh for each bone it hangs from, called after the bone, in the place where it sits on a standing body."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_people import *
import build_people as bp
RED = (.42, .03, .03, PAINT); JADE = (.30, .46, .30, PAINT); BLACK = (.025, .02, .02, PAINT); PEARL = (.86, .82, .74, PAINT); GREEN = (.02, .28, .11, PAINT); WOOD_ = (*WOOD, PAINT); LEA = (*LEATHER, PAINT); CANE = (.50, .34, .14, PAINT); SILVER = (.86, .86, .9, STEEL); IVORY = (.66, .58, .43, PAINT)
C, S_ = math.cos, math.sin

def flat(M, prof, thick=.004, col=None):
    """A blade from its outline: (z, edge y, back y) from hilt to tip. The -y side is ground."""
    R = [[(0, a, z), (thick * k, a + (b - a) * .45, z), (thick * k * .9, a + (b - a) * .88, z), (0, b, z), (-thick * k * .9, a + (b - a) * .88, z), (-thick * k, a + (b - a) * .45, z)] for i, (z, a, b) in enumerate(prof) for k in [1 if i < len(prof) - 2 else .4]]
    M.grid(R, col or (lambda i, j: ST if j in (0, 1, 5) else shade(ST, .72)), uvs=(.2, prof[-1][0] - prof[0][0]))
def grip(M, a, b, r, col): M.tube([(0, 0, a), (0, 0, a * .4 + b * .1), (0, 0, b * .6), (0, 0, b)], [r * .85, r, r * .95, r * .8], col, None, 8)
def nut(M, p, r, col, n=8): M.ball(p, r if isinstance(r, tuple) else (r, r, r), col, None, n, 6)
def ring(M, z, r, w_, col, n=10): M.tube([(0, 0, z - w_), (0, 0, z + w_)], r, col, None, n)

def w_lathi(M): M.tube([(0, 0, -.42), (0, 0, 0), (0, 0, .5), (0, 0, .98)], [.013, .013, .0135, .015], CANE, None, 8); [ring(M, z, .0165, .004, shade(CANE, .55)) for z in (-.25, -.02, .22, .47, .72)]; ring(M, .95, .017, .03, BR); ring(M, -.40, .015, .02, BR)
def w_knife(M): grip(M, -.055, .055, .013, WOOD_); ring(M, .06, .015, .006, BR); flat(M, [(.065, -.016, .012), (.16, -.019, .011), (.25, -.015, .010), (.32, .004, .008)], .003)
def w_pesh(M): grip(M, -.06, .055, .013, IVORY); nut(M, (0, .008, -.062), (.013, .024, .012), IVORY); ring(M, .062, .016, .007, BR); flat(M, [(.07, -.022, .014), (.11, -.014, .012), (.20, -.007, .008), (.30, -.004, .003), (.36, -.002, -.001)], .0055)
def w_khanjar(M):
    grip(M, -.06, .05, .013, JADE); M.tube([(0, 0, -.055), (0, -.012, -.078), (0, -.034, -.085), (0, -.045, -.076)], [.013, .013, .010, .006], JADE, None, 8); [nut(M, (x, -.022, -.088), .0035, RED, 6) for x in (-.010, .010)]; M.ball((0, 0, .058), (.013, .032, .010), JADE, None, 10, 6); nut(M, (0, -.030, .058), .005, RED, 6)
    flat(M, [(.065, -.020, .020), (.13, -.022, .014), (.20, -.012, .016), (.27, .004, .022), (.34, .024, .027)], .0045); M.tube([(.0045, -.002, .08), (.004, 0, .18)], .0025, BR, None, 4)
def w_kukri(M): grip(M, -.055, .055, .0145, BLACK); ring(M, .06, .017, .006, BR); flat(M, [(.065, -.016, .012), (.14, -.014, .014), (.22, -.034, .000), (.30, -.056, -.016), (.36, -.056, -.024), (.42, -.034, -.030)], .005)
def w_sosun(M): hilt(M); flat(M, [(.09, -.016, .014), (.25, -.012, .016), (.42, -.026, .006), (.58, -.050, -.010), (.72, -.058, -.018), (.82, -.036, -.022), (.90, -.012, -.010)], .0045)
def w_tegha(M): hilt(M); flat(M, [(.09, -.026, .024), (.30, -.030, .028), (.55, -.022, .050), (.72, .006, .086), (.82, .050, .110), (.87, .098, .112)], .0055); M.tube([(.006, .018, .12), (.006, .024, .34), (.006, .046, .56)], .003, BR, None, 4)
def w_kora(M): hilt(M); flat(M, [(.09, -.014, .012), (.28, -.020, .004), (.44, -.045, -.018), (.56, -.090, -.040), (.62, -.128, -.036), (.655, -.120, -.008)], .005); nut(M, (.005, -.082, .58), (.002, .013, .013), BR)
def w_aruval(M): grip(M, -.07, .06, .015, WOOD_); ring(M, .065, .018, .008, shade(ST, .5)); flat(M, [(.07, -.016, .014), (.22, -.020, .012), (.38, -.030, .006), (.48, -.052, -.012), (.55, -.086, -.044), (.56, -.112, -.080)], .005)
def w_dao(M): M.tube([(0, 0, -.13), (0, 0, 0), (0, 0, .10)], [.013, .0145, .016], CANE, None, 8); [ring(M, z, .017, .006, RED) for z in (-.10, .08)]; flat(M, [(.10, -.014, .012), (.30, -.022, .014), (.52, -.034, .016), (.60, -.040, .016), (.605, -.030, .014)], .0055)
def straight(M, L, w0, tip=.12, fuller=True): flat(M, [(.09, -w0, w0), (.09 + L * .5, -w0 * .92, w0 * .92), (.09 + L * (1 - tip), -w0 * .85, w0 * .85), (.09 + L * (1 - tip * .3), -w0 * .5, w0 * .5), (.09 + L, -.001, .001)], .0045); fuller and M.tube([(.0046, 0, .12), (.0044, 0, .09 + L * .55)], .0022, shade(ST, .5), None, 4)
def basket(M, col, r=.052):
    for a in (-1.2, -.4, .4, 1.2): M.tube([(S_(a) * .02, -.012, .085), (S_(a) * r * .8, -.03 - r * .55 * C(a), .045), (S_(a) * r * .8, -.03 - r * .55 * C(a), -.02), (S_(a) * .012, -.012, -.072)], .0035, col, None, 5)
    M.ball((0, 0, .085), (.046, .052, .010), col, None, 14, 6); nut(M, (0, 0, -.086), .016, col)
def w_firangi(M): grip(M, -.07, .08, .0145, RED); basket(M, BR); nut(M, (0, 0, -.13), (.006, .006, .036), BR); straight(M, .90, .017)
def w_dhup(M): hilt(M); nut(M, (0, 0, -.125), (.007, .007, .03), BR); straight(M, .92, .020)
def w_rapier(M):
    grip(M, -.065, .07, .0125, BLACK); basket(M, shade(ST, .8), .060); M.tube([(-.11, 0, .092), (0, 0, .092), (.11, 0, .092)], .005, shade(ST, .8), None, 6, (0, 0, 1)); M.ball((0, -.004, .10), (.055, .055, .020), shade(ST, .85), None, 16, 6, (.35, 1)); straight(M, 1.02, .0095, .06, False)
def w_hengdang(M):
    M.tube([(0, 0, -.30), (0, 0, -.1), (0, 0, .08)], [.015, .0155, .016], IVORY, None, 8); [ring(M, z, .0185, .007, BR) for z in (-.29, -.17, .05, .085)]; nut(M, (0, 0, -.315), (.020, .020, .012), BR); flat(M, [(.09, -.017, .014), (.35, -.020, .016), (.65, -.016, .024), (.88, -.002, .036), (.98, .018, .042), (1.04, .042, .046)], .005)
def punch(M, bars=.052):      # two bars run back along the wrist, with grips across the palm
    for z in (-bars, bars): M.tube([(0, .11, z), (0, .02, z), (0, -.055, z)], [.004, .006, .008], BR, None, 6, (1, 0, 0))
    for y in (-.010, .010): M.tube([(0, y, -bars), (0, y, 0), (0, y, bars)], [.006, .0085, .006], BR, None, 8)
def out_blade(M, prof, thick=.006, col=None):      # (how far out, half width)
    R = [[(0, -y, -w), (thick * k, -y, 0), (0, -y, w), (-thick * k, -y, 0)] for i, (y, w) in enumerate(prof) for k in [1 if i < len(prof) - 1 else .2]]; M.grid(R, col or (lambda i, j: ST if j % 2 == 0 else shade(ST, .8)), uvs=(.2, .4), flip=True)
def w_katar(M): punch(M); M.ball((0, -.062, 0), (.010, .016, .060), BR, None, 12, 6); out_blade(M, [(.065, .046), (.16, .036), (.26, .026), (.34, .017), (.36, .017), (.43, .001)], .007); M.tube([(.007, -.09, 0), (.005, -.30, 0)], .003, BR, None, 4)
def w_pata(M):
    R = [[(r * 1.0 * C(TAU * j / 16), y, r * .98 * S_(TAU * j / 16)) for j in range(16)] for y, r in ((.27, .050), (.262, .058), (.16, .050), (.08, .056), (.02, .070), (-.05, .068), (-.09, .042), (-.105, .012))]; M.grid(R, lambda i, j: BR if i in (0, 1, 4, 6, 7) or j % 4 == 0 and i > 2 else shade(ST, .9), flip=False)
    M.grid([[(x * .97, y, z * .97) for x, y, z in r] for r in R], lambda i, j: LEA, flip=True); out_blade(M, [(.10, .021), (.40, .019), (.75, .018), (.95, .015), (1.02, .001)], .0045)
def w_zaghnal(M): M.tube([(0, 0, -.13), (0, 0, .3), (0, 0, .62)], [.013, .012, .014], shade(ST, .6), None, 8); ring(M, .56, .022, .05, BR); nut(M, (0, 0, .64), (.012, .012, .03), BR); M.tube([(0, -.015, .565), (0, -.09, .572), (0, -.165, .545), (0, -.225, .495)], [.020, .017, .011, .001], ST, None, 6, (0, 0, 1)); nut(M, (0, .045, .56), (.014, .03, .018), BR); ring(M, -.12, .017, .012, BR)
def w_bhuj(M): M.tube([(0, 0, -.13), (0, 0, .2), (0, 0, .40)], [.012, .0135, .013], shade(ST, .55), None, 8); [ring(M, z, .018, .008, BR) for z in (-.12, .12, .39)]; nut(M, (0, 0, .425), (.018, .026, .028), BR); M.tube([(0, -.02, .43), (0, -.045, .42), (0, -.052, .39)], [.008, .006, .003], BR, None, 6); flat(M, [(.445, -.018, .016), (.50, -.034, .015), (.58, -.044, .012), (.65, -.022, .012), (.685, .010, .013)], .006)
def flanges(M, n, prof):
    for k in range(n):
        a = TAU * k / n; c, s_ = C(a), S_(a)
        for q in (-1, 1): M.grid([[(c * .008 - s_ * .0035 * q, s_ * .008 + c * .0035 * q, z), (c * r - s_ * .001 * q, s_ * r + c * .001 * q, z)] for r, z in prof], lambda i, j: ST if j else shade(ST, .7), closed=False, flip=q < 0, uvs=(.1, .2))
def w_mace(M):
    M.tube([(0, 0, -.12), (0, 0, .30), (0, 0, .56)], .013, shade(ST, .7), None, 8); [ring(M, z, .0175, .008, BR) for z in (-.11, .08, .50)]; M.ball((0, 0, .60), (.034, .034, .055), ST, None, 12, 8); nut(M, (0, 0, .675), (.011, .011, .024), BR); flanges(M, 8, ((.03, .54), (.064, .575), (.068, .61), (.03, .665)))
def w_shashpar(M):
    M.tube([(0, 0, -.13), (0, 0, .30), (0, 0, .58)], .0125, BR, None, 8); [ring(M, z, .017, .008, shade(ST, .8)) for z in (-.12, .08, .46)]; nut(M, (0, 0, .69), (.012, .012, .035), BR)
    flanges(M, 6, ((.012, .50), (.066, .555), (.074, .59), (.050, .64), (.012, .67)))
def w_greataxe(M):
    M.tube([(0, 0, -.30), (0, 0, .3), (0, 0, .98)], [.015, .0145, .0155], WOOD_, None, 8); [ring(M, z, .019, .010, BR) for z in (-.28, .10, .55)]; ring(M, .88, .024, .09, BR); nut(M, (0, 0, 1.03), (.010, .010, .06), ST); top = [(-.018, .040), (-.08, .055), (-.15, .105), (-.205, .155), (-.225, .145)]
    M.grid([[(-.011 * (1 - i / 4), y, .88 - h), (.011 * (1 - i / 4), y, .88 - h), (.011 * (1 - i / 4), y, .88 + h * .92), (-.011 * (1 - i / 4), y, .88 + h * .92)] for i, (y, h) in enumerate(top)], lambda i, j: ST if i > 2 else shade(ST, .6)); M.tube([(0, .015, .88), (0, .07, .88), (0, .12, .87)], [.016, .012, .001], ST, None, 6)
def leaf(M, z0, L, w_, n=4): M.grid([[(0, -w, z), (.006, 0, z), (0, w, z), (-.006, 0, z)] for z, w in ((z0, .010), (z0 + L * .3, w_), (z0 + L * .55, w_ * .85), (z0 + L, .001))], lambda i, j: ST)
# --- Guns. The right hand closes round the wrist of the stock at the origin, the barrel runs along +Z, and the trigger hangs towards -Y.
def loft(M, secs, col, n=10):
    """A stock from its cross-sections: (z, height of the middle, half width, half height), rounded."""
    M.grid([[(hx * math.copysign(abs(C(a)) ** .7, C(a)), y + hy * math.copysign(abs(S_(a)) ** .7, S_(a)), z) for a in [TAU * (j + .5) / n for j in range(n)]] for z, y, hx, hy in secs], col)
    for z, y, hx, hy in (secs[0], secs[-1]): nut(M, (0, y, z), (hx * .96, hy * .96, .004), col if not callable(col) else col(0, 0), n)
def barrel(M, z0, z1, r0, r1, y, col, bands=(), muzzle=.004):
    M.tube([(0, y, z0), (0, y, (z0 + z1) / 2), (0, y, z1 - .03), (0, y, z1 - .028), (0, y, z1)], [r0, (r0 + r1) / 2, r1, r1 + muzzle, r1 + muzzle], col, None, 10); nut(M, (0, y, z1 + .0005), (r1 * .72, r1 * .72, .002), BLACK, 8)
    for z in bands: M.tube([(0, y - .008, z - .007), (0, y - .008, z + .007)], r0 + .010, BR, None, 10)
    nut(M, (0, y + r1 + .004, z1 - .05), (.002, .004, .008), BR, 6)
def lock(M, x, y, z, match=True, big=1.0):
    M.box((x, y, z), (.003, .014 * big, .045 * big), shade(ST, .55)); M.ball((x + .006, y + .016, z + .018), (.008, .006, .010), shade(ST, .6), None, 8, 5)
    M.tube([(x + .005, y - .004, z + .050), (x + .007, y + .030, z + .052), (x + .006, y + .046, z + .034), (x + .006, y + .040, z + .022)], [.0045, .004, .0035, .003], shade(ST, .6), None, 6)
    if match: M.tube([(x + .006, y + .040, z + .020), (x + .012, y + .044, z + .040), (x + .022, y + .010, z + .060), (x + .018, y - .040, z + .040), (x + .012, y - .050, z + .000)], .0038, (.52, .42, .26, PAINT), None, 6); nut(M, (x + .006, y + .038, z + .018), .0052, (1., .32, .05, PAINT), 6)
def trigger(M, z=.055, y=-.016, guard=True):
    M.tube([(0, y, z), (0, y - .016, z + .004), (0, y - .024, z - .004)], [.004, .003, .002], shade(ST, .6), None, 5)
    if guard: M.tube([(0, y, z - .045), (0, y - .030, z - .022), (0, y - .030, z + .028), (0, y, z + .050)], .003, BR, None, 5)
def rod(M, y, z0, z1): M.tube([(0, y, z0), (0, y, z1)], .0038, WOOD_, None, 6); nut(M, (0, y, z1), .0055, BR, 6)
def studs(M, zs, hx, y, col=BR): [nut(M, (q * hx, y, z), (.003, .006, .006), col, 6) for z in zs for q in (-1, 1)]
def w_toradar(M):
    w = (.20, .075, .035, PAINT); loft(M, [(-.40, -.030, .017, .034), (-.30, -.026, .016, .030), (-.14, -.010, .015, .021), (-.02, -.002, .0145, .017), (.10, .000, .0165, .018), (.50, .004, .014, .013), (.92, .008, .011, .009)], lambda i, j: w)
    ring(M, -.395, .001, .001, w); M.box((0, -.030, -.404), (.018, .036, .005), IVORY); barrel(M, -.03, 1.14, .0155, .0115, .026, lambda i, j: shade(ST, .62) if j % 2 else shade(ST, .5), (.14, .38, .62, .88), .005); lock(M, .016, .004, .02); trigger(M, .035, -.014, False); rod(M, -.010, .30, .98); studs(M, (-.34, -.26, -.18), .0165, -.022); nut(M, (0, .026, -.03), (.017, .017, .010), BR)
def w_longgun(M):
    w = (.11, .045, .022, PAINT); loft(M, [(-.43, -.088, .018, .050), (-.40, -.078, .019, .046), (-.32, -.052, .016, .028), (-.20, -.024, .0145, .019), (-.06, -.002, .0145, .017), (.10, .002, .0165, .018), (.60, .006, .013, .012), (1.16, .010, .010, .008)], lambda i, j: BR if i == 0 else w)
    barrel(M, -.03, 1.42, .0155, .0108, .028, lambda i, j: shade(ST, .55), (.16, .40, .64, .88, 1.12), .006); lock(M, .016, .006, .02); trigger(M, .035, -.012, False); rod(M, -.008, .36, 1.24); studs(M, (-.36, -.28, -.20, -.12), .0165, -.030, IVORY); [nut(M, (0, .028, z), (.0165, .0165, .010), SILVER) for z in (.02, 1.30)]
def w_musket(M):
    w = (.24, .11, .05, PAINT); loft(M, [(-.39, -.064, .021, .060), (-.37, -.062, .023, .060), (-.28, -.044, .020, .040), (-.14, -.016, .0165, .023), (-.02, -.002, .016, .019), (.12, .002, .0195, .021), (.55, .006, .016, .014), (1.00, .010, .012, .009)], lambda i, j: w)
    M.box((0, -.064, -.394), (.021, .060, .004), shade(ST, .6)); barrel(M, -.03, 1.14, .0185, .0135, .030, lambda i, j: shade(ST, .68), (), .003); lock(M, .019, .006, .02, True, 1.15); trigger(M, .045, -.018); rod(M, -.010, .34, 1.02); [M.tube([(0, .008, z - .010), (0, .008, z + .010)], .024, shade(ST, .55), None, 10) for z in (.52, .96)]
def w_carbine(M):
    w = (.16, .07, .035, PAINT); loft(M, [(-.32, -.056, .019, .050), (-.24, -.040, .018, .036), (-.12, -.014, .015, .021), (-.02, -.002, .015, .018), (.10, .002, .018, .020), (.48, .008, .013, .011)], lambda i, j: w)
    M.box((0, -.056, -.324), (.019, .050, .004), BR); barrel(M, -.03, .62, .0175, .0130, .028, lambda i, j: shade(ST, .66), (.44,), .003); lock(M, .018, .006, .02, False, 1.1); trigger(M, .045, -.018); rod(M, -.008, .22, .54)
def w_pistol(M):
    w = (.10, .04, .02, PAINT); M.tube([(0, .012, .10), (0, .004, .04), (0, -.018, -.01), (0, -.050, -.060), (0, -.078, -.098)], [.016, .016, .015, .0155, .018], w, None, 10); M.ball((0, -.088, -.112), (.023, .025, .025), BR, None, 12, 8)
    loft(M, [(.02, .008, .0155, .017), (.12, .012, .0145, .015), (.30, .016, .011, .010)], lambda i, j: w); barrel(M, .02, .42, .0145, .0115, .030, lambda i, j: shade(ST, .7), (), .003); lock(M, .015, .012, .06, False, .9); trigger(M, .075, -.004); rod(M, .004, .16, .36)
def w_sherbacha(M):
    w = (.14, .055, .025, PAINT); loft(M, [(-.34, -.080, .018, .046), (-.25, -.050, .017, .030), (-.12, -.016, .0155, .020), (-.02, -.002, .0155, .018), (.12, .002, .019, .020), (.36, .006, .014, .012)], lambda i, j: w)
    M.tube([(0, .030, -.03), (0, .030, .30), (0, .030, .46), (0, .030, .53), (0, .030, .535)], [.019, .0165, .022, .033, .034], BR, None, 12); nut(M, (0, .030, .536), (.029, .029, .002), BLACK, 12); lock(M, .019, .006, .02, False, 1.1); trigger(M, .045, -.018); studs(M, (-.28, -.2), .0165, -.036)
def w_pike(M): M.tube([(0, 0, -1.25), (0, 0, 0), (0, 0, 1.3), (0, 0, 2.30)], [.0175, .0175, .0165, .0125], (.34, .22, .11, PAINT), None, 8); ring(M, -1.22, .020, .03, shade(ST, .5)); M.tube([(0, 0, 2.22), (0, 0, 2.34)], .0155, shade(ST, .55), None, 8); leaf(M, 2.33, .17, .019); [M.box((q * .0145, 0, 2.05), (.0015, .006, .17), shade(ST, .5)) for q in (-1, 1)]
def w_ballam(M): bp.pole(M, -.55, .82, .014); ring(M, .82, .021, .035, BR); leaf(M, .85, .28, .040); nut(M, (0, 0, .78), (.026, .026, .03), RED)
def w_sang(M): M.tube([(0, 0, -.72), (0, 0, 0), (0, 0, 1.02)], .0125, shade(ST, .62), None, 8); [ring(M, z, .018, .010, BR) for z in (-.70, -.12, .12, .60, 1.0)]; M.grid([[(C(TAU * j / 8) * r, S_(TAU * j / 8) * r, z) for j in range(8)] for z, r in ((1.02, .014), (1.06, .022), (1.14, .015), (1.34, .001))], lambda i, j: ST if j % 2 else shade(ST, .8))
def w_bhala(M): bp.pole(M, -.80, 1.48, .0125); ring(M, 1.48, .018, .03, BR); leaf(M, 1.50, .22, .020); M.grid([[(0, .012, z), (0, .012 + ln, z - .02 + .05 * S_(ln * 30))] for z, ln in ((1.44, .20), (1.38, .22), (1.32, .20), (1.26, .16))], lambda i, j: RED, closed=False); M.grid([[(.001, .012, z), (.001, .012 + ln, z - .02 + .05 * S_(ln * 30))] for z, ln in ((1.44, .20), (1.38, .22), (1.32, .20), (1.26, .16))], lambda i, j: RED, closed=False, flip=True)
def w_trishul(M):
    bp.pole(M, -.70, 1.0, .0135); ring(M, 1.0, .021, .03, BR); leaf(M, 1.02, .30, .017); nut(M, (0, 0, .93), (.028, .028, .032), RED)
    for q in (-1, 1): M.tube([(0, 0, 1.03), (0, q * .055, 1.045), (0, q * .082, 1.10), (0, q * .072, 1.18), (0, q * .080, 1.27)], [.009, .009, .008, .007, .001], ST, None, 6)
def w_gandasa(M): bp.pole(M, -.62, 1.06, .0155); [ring(M, z, .021, .012, shade(ST, .5)) for z in (.62, 1.02)]; flat(M, [(.60, -.030, -.012), (.70, -.090, -.012), (.88, -.110, -.012), (1.04, -.085, -.012), (1.10, -.030, -.012)], .006)
def w_ankus(M): M.tube([(0, 0, -.12), (0, 0, .2), (0, 0, .46)], [.012, .013, .013], BR, None, 8); [ring(M, z, .018, .007, RED) for z in (-.10, .10)]; leaf(M, .46, .16, .017); M.tube([(0, 0, .46), (0, -.055, .50), (0, -.10, .46), (0, -.098, .40), (0, -.07, .37)], [.010, .010, .009, .006, .001], ST, None, 6)
def bow_(M, pts, rad, cols, grip_=(4,)): M.tube([(0, y, z) for y, z in pts], rad, cols, None, 8)
def w_bamboobow(M): P = [(-.055, -.55), (.020, -.42), (.045, -.22), (.030, 0), (.045, .22), (.020, .42), (-.055, .55)]; P = [(-(y - .030), z) for y, z in P]; bow_(M, P, [.006, .009, .012, .014, .012, .009, .006], lambda i, j: RED if i in (2, 6) else (shade(CANE, .45) if i in (4,) else CANE))
def w_steelbow(M): P = [(-.03, -.55), (.06, -.50), (.13, -.36), (.10, -.18), (0, 0), (.10, .18), (.13, .36), (.06, .50), (-.03, .55)]; M.tube([(0, y, z) for y, z in P], [.006, .008, .010, .012, .013, .012, .010, .008, .006], lambda i, j: BR if i in (1, 9, 3, 7) else (RED if i == 5 else shade(ST, .75)), None, 8)

def s_rhino(M): dish(M, .28, .065, (.30, .16, .055, PAINT), (.13, .06, .025, PAINT), BR, False); [M.ball((.17 * C(TAU * k / 12), -.052, .17 * S_(TAU * k / 12)), (.007, .006, .007), BR, None, 6, 4) for k in range(12)]
def s_cane(M):
    dish(M, .27, .10, CANE, shade(CANE, .6), RED); [M.tube([(r * C(TAU * j / 28), -.10 * (1 - (r / .27) ** 2) - .004, r * S_(TAU * j / 28)) for j in range(29)], .006, shade(CANE, .7 + .3 * (k % 2)), None, 5, (0, 1, 0)) for k, r in enumerate((.05, .085, .12, .155, .19, .225))]
    M.ball((0, -.10, 0), (.05, .03, .05), BR, None, 12, 6)
def s_madu(M):
    dish(M, .115, .04, (.8, .8, .85, STEEL), BR, BR)
    for q in (-1, 1): P = [(q * .012 * S_(t * 14), -.012 + .012 * C(t * 14), q * (.03 + .42 * t)) for t in [i / 16 for i in range(17)]]; M.tube(P, [.017 * (1 - .8 * i / 16) for i in range(17)], lambda i, j: shade((.10, .07, .05, PAINT), .6 + .6 * (i % 2)), None, 7); nut(M, (q * .012 * S_(14), -.012 + .012 * C(14), q * .465), (.005, .005, .022), ST)
def s_naga(M):
    R = [[(x * (.92 + .08 * abs(z) / .5), -.030 * (1 - (x / .20) ** 2), z) for x in np.linspace(-.20, .20, 9)] for z in np.linspace(-.62, .52, 10)]; col = lambda i, j: shade((.10, .05, .03, PAINT), 1.2) if i not in (2, 7) else RED
    M.grid(R, col, closed=False, flip=True, uvs=(.4, 1.1)); M.grid([[(x, y + .008, z) for x, y, z in r] for r in R], lambda i, j: LEA, closed=False)
    for q in (-1, 1):
        M.tube([R[i][0 if q < 0 else 8] for i in range(10)], .008, CANE, None, 5); rng = np.random.default_rng(3)
        for i in range(26): z = -.58 + 1.06 * i / 25; x = q * (.186 + .015 * abs(z)); M.tube([(x, 0, z), (x + q * .035, .004, z - .015 + .01 * rng.random()), (x + q * .06, .008, z - .06)], [.007, .006, .001], (.75, .22, .10, PAINT) if i % 4 == 0 else IVORY, None, 4)
    for z in (-.28, .28): M.ball((0, -.034, z), (.05, .012, .05), IVORY, None, 10, 5)
    for s_ in (-1, 1): M.tube([(s_ * .055, -.01, -.075), (s_ * .012, .0, -.055), (0, .002, 0), (s_ * .012, .0, .055), (s_ * .055, -.01, .075)], .0085, LEA, None, 6)
def s_target(M):
    dish(M, .27, .06, (.8, .8, .85, STEEL), shade(BR, .9), BR); M.tube([(0, -.066, -.13), (0, -.072, 0), (0, -.066, .15)], .010, BR, None, 6); M.tube([(-.09, -.066, .05), (0, -.072, .05), (.09, -.066, .05)], .010, BR, None, 6, (0, 0, 1)); [M.ball((.24 * C(TAU * k / 16), -.024, .24 * S_(TAU * k / 16)), (.008, .008, .008), BR, None, 6, 4) for k in range(16)]

def skull(M, col, r=(.092, .114, .100), z=-.060, n=24, k=9): M.ball((0, -.012, z), r, col, None, n, k, (0, .5))
def curtain(M, a0, a1, drop, flare=.05, code=(.55, .55, .58, MAIL)):
    A = [math.radians(a0 + (a1 - a0) * j / 26) for j in range(27)]; R = [[((.092 + flare * t) * C(a), -.010 + (.111 + .020 * max(0, S_(a)) * (1 - t * .6) + (flare - .006) * t) * S_(a), -.062 - drop * t) for a in A] for t in [i / 6 for i in range(7)]]
    M.grid(R, lambda i, j: code, closed=False, flip=True, uvs=(.55, .22)); M.grid([[(x * .985, y * .985, z) for x, y, z in r] for r in R], lambda i, j: (*[c * .4 for c in code[:3]], code[3]), closed=False, uvs=(.55, .22))
def h_coif(M): skull(M, (.6, .6, .63, MAIL), (.093, .115, .094)); curtain(M, -58, 238, .25, .075, (.6, .6, .63, MAIL)); M.tube([(.093 * C(a), -.012 + .115 * S_(a), -.062) for a in [TAU * j / 24 for j in range(25)]], .004, LEA, None, 5, (0, 0, 1))
def h_turbanhelm(M): skull(M, lambda i, j: BR if j % 6 == 0 and i > 1 else (.88, .88, .92, STEEL), (.088, .110, .125), -.040); M.tube([(0, -.012, .08), (0, -.012, .10), (0, -.012, .145)], [.012, .008, .001], BR, None, 8); wound(M, (.116, .136, .050), -.060, winds(6, .40, 1.9, -.60, .55, .26, .01, .012, .8), seed=6); curtain(M, 10, 170, .16, .04)
def h_morion(M):
    skull(M, (.72, .72, .76, STEEL), (.093, .118, .112), -.055); M.grid([[(q * .006, -.012 + (.120 + h) * C(a), -.055 + (.112 + h) * S_(a)) for a in [math.pi * i / 16 for i in range(17)]] for q, h in ((-1, 0), (-.5, .045), (.5, .045), (1, 0))], lambda i, j: BR if i == 1 else (.72, .72, .76, STEEL), closed=False)
    R = [[((.088 + .055 * t) * C(TAU * j / 28), -.012 + (.112 + .085 * t) * S_(TAU * j / 28), -.055 + t * (.075 * abs(S_(TAU * j / 28)) ** 3 - .020)) for j in range(28)] for t in (0, .5, 1, 1.01, .5, 0)]; M.grid(R, lambda i, j: BR if i in (2, 3) else (.72, .72, .76, STEEL)); M.tube([(.07, .10, -.05), (.09, .15, .03), (.06, .20, .10), (.02, .23, .08)], [.004, .018, .020, .003], RED, None, 6)
def h_plumed(M):
    bp.h_helmet(M); [M.tube([(x, -.105, .02), (x * 1.5, -.095, .10), (x * 2.1, -.05, .19), (x * 2.4, .015, .235)], [.004, .017, .020, .002], PEARL, None, 6) for x in (-.042, .042)]; M.tube([(0, -.012, .10), (0, -.012, .20)], [.007, .001], ST, None, 6); jewel(M, -.140, -.005)
def h_padcap(M):
    skull(M, lambda i, j: dye(.95 if j % 3 else .45), (.092, .114, .098)); A = [math.radians(-40 + 260 * j / 26) for j in range(27)]
    M.grid([[((.093 + .012 * t) * C(a), -.010 + (.112 + .012 * t) * S_(a), -.060 - (.105 + .05 * max(0, S_(a))) * t) for a in A] for t in [i / 4 for i in range(5)]], lambda i, j: dye(.9 if j % 3 else .45) if i < 4 else dye(.9, DYE2), closed=False, flip=True); M.tube([(.093 * C(a), -.012 + .115 * S_(a), -.060) for a in [TAU * j / 24 for j in range(25)]], .008, dye(.9, DYE2), None, 6, (0, 0, 1)); nut(M, (0, -.012, .045), .012, dye(.9, DYE2))
def plume(M, col, n=7):
    """One heron's plume, curling back from the jewel."""
    for s_, w, l in ((-1, .020, 0), (0, .026, .010), (1, .020, 0)):
        M.tube([(.004 * s_, -.150, .0), (.008 * s_, -.146, .045), (.014 * s_, -.128, .095 + l), (.020 * s_, -.095, .135 + l), (.026 * s_, -.050, .150 + l), (.030 * s_, -.015, .135 + l)], [.002, w * .28, w * .42, w * .5, w * .36, .001], col, None, 6)
def h_kalgi(M): bp.h_mughal(M); plume(M, BLACK); M.ball((0, -.162, -.008), (.014, .006, .024), BR, None, 8, 6); nut(M, (0, -.169, -.004), (.007, .004, .010), RED)
def h_pearlturban(M):
    bp.h_mughal(M); plume(M, PEARL); [[M.ball((.126 * C(a), -.012 + .151 * S_(a), -.050 + .012 * k + .018 * C(a + 1.6 + k * .5)), (.0052,) * 3, PEARL, None, 5, 3) for a in [TAU * j / 34 for j in range(34)]] for k in (0, 2, 4)]; [M.ball((.088 + .006 * i, -.03 - .001 * i, -.10 - .011 * i), (.0045,) * 3, PEARL, None, 5, 3) for i in range(8)]
def h_peshwai(M):
    wound(M, (.130, .146, .058), -.040, winds(9, .30, 2.2, -.62, .60, .17, .01, .010), seed=7); M.ball((0, -.012, .008), (.118, .130, .020), dye(.9, DYE2), None, 20, 6, (0, .5)); M.ball((.045, -.055, .022), (.060, .058, .030), dye(1, DYE2), None, 12, 6, (0, .55)); [M.tube([(.105, -.02 + .012 * k, .005), (.115, .04 + .01 * k, -.03), (.10, .09 + .006 * k, -.09)], [.007, .006, .004], BR, None, 5) for k in (0, 1)]
def h_karakul(M):
    rng = np.random.default_rng(5); n = 26; R = [[((.090 + .004 * rng.random()) * k * C(TAU * j / n), -.012 + (.120 + .004 * rng.random()) * k * S_(TAU * j / n) * (1 + .05 * abs(S_(TAU * j / n))), z + .022 * abs(S_(TAU * j / n)) * (z > 0)) for j in range(n)] for z, k in ((-.075, 1.04), (-.05, 1.06), (-.02, 1.05), (.01, 1.0), (.03, .92), (.022, .5), (.018, .02))]
    M.grid(R, lambda i, j: shade((.10, .085, .075, PAINT), .85 + .3 * rng.random()))
def h_bonnet(M):
    """White linen with a lace edge, the crown standing up over pinned hair."""
    LIN = (.74, .71, .64, PAINT); rng = np.random.default_rng(4); A = [math.radians(-16 + 212 * j / 30) for j in range(31)]; R = []
    for i in range(13):
        t = i / 12; ph = math.pi * (.02 + .60 * t); up = math.sin(ph); R.append([((.006 + .098 * up + .004 * math.sin(j * 1.7) * t) * C(a), .006 + (.006 + .112 * up + .005 * math.sin(j * 1.7) * t) * S_(a) * (1 + .22 * max(0, S_(a))), -.052 + .085 * math.cos(ph) + .020 * max(0, S_(a)) * up) for j, a in enumerate(A)])
    M.grid(R, lambda i, j: shade(LIN, .90 + .1 * (j % 2)), closed=False, flip=True); M.grid([[(x * .97, y * .97, z - .003) for x, y, z in r] for r in R], lambda i, j: shade(LIN, .6), closed=False)
    L_ = [[(lambda q: (q[0] * (1 + .03 * t), q[1] - .004 * t, q[2] - .062 * t * (1 - max(0, S_(a)) * .25)))(R[-1][j]) for j, a in enumerate(A)] for t in (0, .5, 1)]
    M.grid(L_, lambda i, j: shade(LIN, .90 + .1 * (j % 2)), closed=False, flip=True); M.grid([[(x * .97, y * .97, z) for x, y, z in r] for r in L_], lambda i, j: shade(LIN, .6), closed=False)
    F_ = [[((.101 + .030 * t) * C(a), -.018 - .060 * abs(S_(a)) ** .8 - .012 * t + .008 * (-1) ** j * t, -.148 + .172 * abs(S_(a)) ** .62 + .030 * t * abs(S_(a)) + .004 * (-1) ** j * t) for j, a in enumerate([math.radians(180 + 180 * q / 48) for q in range(49)])] for t in (0, .5, 1)]
    M.grid(F_, lambda i, j: shade(LIN, 1.05 if i < 2 else .9), closed=False); M.grid([[(x, y + .003, z) for x, y, z in r] for r in F_], lambda i, j: shade(LIN, .8), closed=False, flip=True)
def h_furcap(M):
    rng = np.random.default_rng(9); n = 30; RG = [[((.104 + b) * (1 + .05 * rng.random()) * C(TAU * j / n), -.012 + (.126 + b) * (1 + .05 * rng.random()) * S_(TAU * j / n), z + .006 * rng.random()) for j in range(n)] for z, b in ((-.078, -.008), (-.080, .010), (-.062, .020), (-.040, .020), (-.022, .008), (-.020, -.010))]
    M.ball((0, -.012, -.050), (.096, .118, .125), lambda i, j: dye(.95 if j % 6 else .6, DYE2), None, 24, 8, (0, .5)); M.grid(RG, lambda i, j: shade((.16, .095, .05, PAINT), .6 + .6 * rng.random())); nut(M, (0, -.012, .078), (.010, .010, .012), BR)
def h_grand(M):
    """The great white turban of Istanbul and the elder scholars."""
    wound(M, (.148, .166, .105), .006, winds(10, .48, 1.6, -.70, .74, .20, .01, .010, .7), seed=12, tones=(.86, 1.)); M.ball((0, -.012, .09), (.052, .056, .065), RED, None, 14, 6, (0, .5))
def h_court(M):
    """A stiff black gauze hat of the east."""
    n = 24; M.grid([[((.090 + d) * C(TAU * j / n), -.012 + (.112 + d) * S_(TAU * j / n), z) for j in range(n)] for z, d in ((-.078, .003), (-.02, .004), (.03, .0), (.034, -.03), (.034, -.085))], lambda i, j: BLACK); M.grid([[(.080 * C(TAU * j / n), .030 + .060 * S_(TAU * j / n), z) for j in range(n)] for z in (.03, .085, .09)], lambda i, j: shade(BLACK, 1.3)); M.ball((0, -.124, -.03), (.010, .005, .012), JADE, None, 8, 6)
def h_spire(M):
    """A tall white pointed cap of Ayutthaya."""
    LIN = (.74, .71, .64, PAINT); M.tube([(0, -.012, -.07), (0, -.012, -.03), (0, -.010, .03), (0, -.006, .10), (0, .0, .17), (0, .004, .215)], [.100, .104, .082, .050, .020, .003], LIN, None, 20); [M.tube([((.101) * C(a), -.012 + .105 * S_(a), -.066 + dz) for a in [TAU * j / 24 for j in range(25)]], .005, BR, None, 5, (0, 0, 1)) for dz in (0, .018)]
def h_jaapi(M):
    n = 36; f = lambda t: .10 * (1 - t) ** 1.6 + .035 * (1 - t); R = [[(.27 * t * C(TAU * j / n), -.012 + .27 * t * S_(TAU * j / n), -.035 + f(t)) for j in range(n)] for t in (0.01, .18, .36, .55, .75, .92, 1.)]
    M.grid(R, lambda i, j: RED if i == 5 or i == 2 else ((.05, .20, .10, PAINT) if i == 3 and j % 6 < 3 else CANE), flip=True); M.grid([[(x, y, z - .006) for x, y, z in r] for r in R], lambda i, j: shade(CANE, .6)); [M.ball((.225 * C(TAU * k / 9), -.012 + .225 * S_(TAU * k / 9), -.035 + f(.83) + .004), (.022, .022, .005), BR, None, 8, 4) for k in range(9)]; nut(M, (0, -.012, .10), (.018, .018, .03), RED)
def h_diadem(M):
    bp.h_veil(M); A = [math.radians(200 + 140 * j / 16) for j in range(17)]; P = [(.096 * C(a), -.005 + .112 * S_(a), -.034 + .004 * abs(C(a))) for a in A]; M.tube(P, .0045, BR, None, 5, (0, 0, 1))
    for j, (x, y, z) in enumerate(P[1:-1]): h = .020 + .018 * (1 - abs(j - 7) / 8); M.ball((x * 1.02, y * 1.02, z + h * .6), (.0055, .0035, h * .6), BR, None, 6, 5); M.ball((x * 1.03, y * 1.03, z + h * .4), (.003,) * 3, RED if j % 2 else GREEN, None, 5, 3); M.ball((x * 1.01, y * 1.02, z - .012), (.003,) * 3, PEARL, None, 5, 3)
def h_mukut(M):
    n = 30; R = [[((.093 + d) * C(TAU * j / n), -.012 + (.115 + d) * S_(TAU * j / n), z + (.030 * abs(S_(TAU * j * 2.5 / n + .0)) if i == 3 else 0)) for j in range(n)] for i, (z, d) in enumerate(((-.075, .002), (-.055, .010), (-.02, .006), (.012, .012)))]; M.grid(R, lambda i, j: BR); M.grid([[(x * .97, y * .97, z) for x, y, z in r] for r in R], lambda i, j: shade(BR, .6), flip=True)
    skull(M, dye(.9, DYE2), (.090, .112, .110), -.06); [M.ball((0, -.012, z), (r, r, h), BR, None, 12, 6) for z, r, h in ((.065, .045, .022), (.095, .030, .020), (.120, .016, .022), (.150, .005, .024))]; [M.ball((.106 * C(TAU * k / 10), -.012 + .128 * S_(TAU * k / 10), -.035), (.009, .009, .011), (RED, GREEN)[k % 2], None, 7, 5) for k in range(10)]; jewel(M, -.150, .0)

# --- Worn things ------------------------------------------------------------------
def worn(name, sex, fn):
    arm, B = mh.skeleton(sex, SRC); fr = mh.FRAME[sex]; P = mh.shape(fr['sex'], mh.MIX, muscle=fr['muscle'], extra=fr['extra']); fit = mh.Fit(P, B, mh.HEAD[sex]); Q = fit(P)
    bpy.ops.wm.read_factory_settings(use_empty=True); T = np.unique(np.concatenate([np.array(f) for f in mh.F['helper-tights']])); Y = Q[T]; from mathutils.bvhtree import BVHTree; tree = BVHTree.FromPolygons([tuple(p) for p in Q], mh.F['body'])
    parts = {}; part = lambda b: parts.setdefault(b, Mesh())
    class X: pass
    x = X(); x.B, x.Y, x.part, x.fem, x.H, x.Q, x.tree = B, Y, part, sex == 'f', B['Head'][2] / 1.6, Q, tree
    ua, la, hd = B['upperarm_l'], B['lowerarm_l'], B['hand_l']; isarm = Y[:, 2] > ua[2] - .16
    def limb(s, u, up=0.):      # a ring of the forearm: u 0 elbow, 1 wrist
        ex = la[0] + (hd[0] - la[0]) * u; m = isarm & (np.abs(np.abs(Y[:, 0]) - ex) < .03) & (Y[:, 0] * s > 0); c = Y[m].mean(0); r = np.linalg.norm(Y[m][:, 1:] - c[1:], axis=1).mean() + up; return ex * s, c, r
    def cuff(b, s, rows, col, n=16, uvs=(.35, .25)):      # rows: (u, how far off the skin)
        R = []
        for u, up in rows: ex, c, r = limb(s, u, up); R.append([(ex, c[1] + r * C(TAU * j / n), c[2] + r * S_(TAU * j / n)) for j in range(n)])
        part(b).grid(R, col, flip=s > 0, uvs=uvs)
    x.limb, x.cuff = limb, cuff
    def leg(s, z, up=0.): m = (np.abs(Y[:, 2] - z) < .025) & (Y[:, 0] * s > 0) & (~isarm); c = Y[m].mean(0); return c, (np.abs(Y[m] - c).max(0)[:2] * .5 + np.linalg.norm(Y[m][:, :2] - c[:2], axis=1).mean() * .5) + up
    def shin(b, s, rows, col, n=16, a0=0., a1=TAU, uvs=(.4, .35)):
        R = []; full = a1 - a0 > 6.2
        for z, up in rows: c, r = leg(s, z, up); R.append([(c[0] + r[0] * C(a0 + (a1 - a0) * j / (n if full else n - 1)), c[1] + r[1] * S_(a0 + (a1 - a0) * j / (n if full else n - 1)), z) for j in range(n)])
        part(b).grid(R, col, closed=full, uvs=uvs)
    x.shin, x.leg = shin, leg
    def shoe(s, up, col, top=.10, sole=None, curl=0., gold=None):      # the foot's own outline, let out
        fv = Y[(Y[:, 2] < .10) & (Y[:, 0] * s > 0) & ~isarm]; ys = np.linspace(fv[:, 1].min(), fv[:, 1].max(), 11); R = []; M = part('foot_' + ('l' if s > 0 else 'r')); st = []
        for i, y in enumerate(ys):
            m = np.abs(fv[:, 1] - y) < .022; q = fv[m]; cx = (q[:, 0].min() + q[:, 0].max()) / 2; hw = (q[:, 0].max() - q[:, 0].min()) / 2 + up; ht = min(top, q[:, 2].max() + up); y_ = y + (-up if i == 0 else up if i == 10 else 0); hw *= .62 if i in (0, 10) else 1; st.append((cx, hw, y_, ht)); R.append([(cx + hw * C(a), y_, max(.002, ht * max(0, S_(a)) ** .7)) for a in [math.pi * j / 12 for j in range(13)]])
        if col: M.grid(R, col, closed=False, flip=True, uvs=(.2, .28)); M.grid([R[0], [tuple(np.mean(R[0], 0) + [0, -.008, 0])] * 13], lambda i, j: col(0, j), closed=False)
        if sole: M.grid([[(cx - hw * 1.05, y, z), (cx + hw * 1.05, y, z)] for cx, hw, y, _ in st for z in (.014,)], lambda i, j: sole, closed=False); M.grid([[(cx - hw * 1.05, y, .014), (cx - hw * 1.05, y, 0), (cx + hw * 1.05, y, 0), (cx + hw * 1.05, y, .014)] for cx, hw, y, _ in st], lambda i, j: sole, closed=False)
        cx, hw, y, ht = st[0]
        if curl: M.tube([(cx, y + .05, .030), (cx, y + .004, .030), (cx, y - .024, .040), (cx, y - .030, .066), (cx, y - .012, .080)][:5], [.026, .020, .012, .007, .003], gold or col(0, 0), None, 8)
        return st
    x.shoe = shoe
    def chain(z_front, dip, count, r, col, up=.012, drop=None, M=None):
        """Beads lying on the chest: from the back of the neck down to dip below the collar."""
        M = M or part('spine_03'); ny = .022; pts = []
        for j in range(count):
            a = TAU * j / count - math.pi / 2; z = z_front * x.H + .022 * S_(a) - dip * max(0, -S_(a)) ** 3; d = (C(a), S_(a), 0); h = tree.ray_cast(Vector((0, ny, z)), Vector(d)); rr = min((h[3] if h[0] else .08), .17) + up; p = np.array([d[0] * rr, ny + d[1] * rr, z]); pts.append(p); M.ball(p, (r,) * 3, col(j) if callable(col) else col, None, 6, 4)
        return pts[0]
    x.chain = chain; fn(x)
    for b, M in parts.items(): M.finish(b)
    print(name, 'tris', sum(len(p.vertices) - 2 for o in bpy.data.objects for p in o.data.polygons)); bp.save(name)

SIDES = ((1, 'l'), (-1, 'r'))
STL = (.86, .86, .9, STEEL); ML = (.6, .6, .63, MAIL)
def g_bracer(x): x.cuff('lowerarm_l', 1, [(.35, .012), (.36, .022), (.65, .021), (.93, .017), (.94, .008)], lambda i, j: BR if i in (0, 4) or j == 4 and i % 2 else shade(LEA, 2.2)); [x.cuff('lowerarm_l', 1, [(u, .020), (u, .026), (u + .05, .026), (u + .05, .020)], lambda i, j: shade(LEA, 1.0)) for u in (.45, .78)]
def vam(x, col, up=.024):
    for s, d in SIDES: x.cuff('lowerarm_' + d, s, [(.02, up - .012), (.03, up + .006), (.12, up + .004), (.50, up), (.88, up - .002), (.97, up + .004), (.98, up - .010)], col)
def g_dastana(x): vam(x, lambda i, j: BR if i in (0, 1, 5, 6) else STL)
def g_giltarm(x): vam(x, lambda i, j: BR if i in (0, 1, 5, 6) or (j + i) % 4 == 0 else STL); [[x.part('lowerarm_' + d).ball((lambda q: (q[0], q[1][1], q[1][2] + q[2]))(x.limb(s, u, .026)), (.011, .011, .006), RED, None, 8, 5) for u in (.28, .5, .72)] for s, d in SIDES]
def backhand(x, col, trim, r=(.052, .044, .016)):
    for s, d in SIDES: h = x.B['hand_' + d]; m = x.B['middle_01_' + d]; c = (np.array(h) + np.array(m)) / 2; x.part('hand_' + d).ball((c[0], c[1], c[2] + .010), r, col, None, 14, 7, (0, .5)); trim and x.part('hand_' + d).tube([(c[0] + r[0] * C(a), c[1] + r[1] * S_(a), c[2] + .010) for a in [TAU * j / 14 for j in range(15)]], .003, trim, None, 5, (0, 0, 1))
def g_mailglove(x): vam(x, lambda i, j: LEA if i in (0, 1, 5, 6) else ML, .021); backhand(x, ML, LEA)
def g_kidglove(x):
    for s, d in SIDES: x.cuff('lowerarm_' + d, s, [(.62, .034), (.64, .036), (.80, .022), (.96, .012)], lambda i, j: BR if i == 0 else IVORY)
    backhand(x, IVORY, None)
def torus(M, c, R, r, col, axis=0, n=14): ax = [(0, 1, 0), (0, 0, 1)] if axis == 0 else ([(1, 0, 0), (0, 0, 1)] if axis == 1 else [(1, 0, 0), (0, 1, 0)]); u, v = np.array(ax[0], float), np.array(ax[1], float); M.tube([np.array(c) + (u * C(TAU * j / n) + v * S_(TAU * j / n)) * R for j in range(n + 1)], r, col, None, 6, tuple(np.eye(3)[axis]))
def finger(x, d, f): a, b = np.array(x.B[f'{f}_01_{d}']), np.array(x.B[f'{f}_02_{d}']); return a + (b - a) * .55
def g_thumbring(x): a, b = np.array(x.B['thumb_02_r']), np.array(x.B['thumb_03_r']); c = (a + b) / 2; x.part('thumb_02_r').ball(c, (.0135, .0135, .0135), JADE, None, 10, 6, (.28, .72))
def g_kangan(x): [[torus(x.part('lowerarm_' + d), (x.limb(s, .90 - .035 * k)[0], x.limb(s, .9)[1][1], x.limb(s, .9)[1][2]), x.limb(s, .9, .016)[2], .0052 if k != 1 else .0065, BR if k != 1 else RED) for k in range(3)] for s, d in SIDES]
def g_sandals(x):
    for s, d in SIDES: st = x.shoe(s, .012, None, sole=shade(LEA, 2.0)); M = x.part('foot_' + d); [M.tube([(cx + (hw + .004) * C(a), y, .004 + (ht + .010) * S_(a)) for a in [math.pi * j / 8 for j in range(9)]], .007, shade(LEA, 2.6), None, 5, (0, 1, 0)) for cx, hw, y, ht in (st[3], st[4])]; nut(M, (st[3][0], st[3][2], st[3][3] + .016), .010, BR)
def tall(x, z1, col, trim=None, up=.020):
    for s, d in SIDES: x.shoe(s, .018, lambda i, j: col, .115, shade(LEA, .6)); x.shin('calf_' + d, s, [(.075, up), (.12, up + .002), (.20, up + .002), (z1 - .02, up + .006), (z1, up + .010), (z1, up - .006)], lambda i, j: trim if trim and i >= 4 else col)
def g_boots(x): tall(x, .40, shade(LEA, 1.7), shade(LEA, 2.8))
def g_mailboots(x): tall(x, .44, ML, BR, .018)
def g_jutti(x): [x.shoe(s, .015, lambda i, j: BR if i % 3 == 0 or j == 6 else (.40, .03, .05, PAINT), .085, shade(LEA, .8), 1, BR) for s, d in SIDES]
def g_mojari(x):
    for s, d in SIDES: st = x.shoe(s, .016, lambda i, j: BR if i == 0 or j == 6 else (.30, .03, .07, PAINT), .085, BR, 1, BR); M = x.part('foot_' + d); [M.ball((cx + (hw + .002) * C(a), y, (ht + .002) * S_(a) ** .7), (.004,) * 3, PEARL if j % 2 else RED, None, 5, 3) for cx, hw, y, ht in st[1:6] for j, a in enumerate([math.pi * k / 8 for k in range(1, 8)])]
def g_paduka(x):
    for s, d in SIDES: st = x.shoe(s, .010, None, sole=SILVER); M = x.part('foot_' + d); cx, hw, y, ht = st[2]; M.tube([(cx - s * .012, y, .01), (cx - s * .012, y, ht + .02)], [.005, .006], SILVER, None, 7); nut(M, (cx - s * .012, y, ht + .030), .012, BR)
def g_greaves(x):
    for s, d in SIDES:
        x.shin('calf_' + d, s, [(.13, .018), (.14, .026), (.24, .026), (.36, .028), (.44, .034), (.45, .026)], lambda i, j: BR if i in (0, 1, 4, 5) or j in (0, 13) else STL, 14, math.pi * 1.02, math.pi * 1.98); [x.shin('calf_' + d, s, [(z, .018), (z, .024), (z + .02, .024), (z + .02, .018)], lambda i, j: LEA) for z in (.18, .38)]; c, r = x.leg(s, .455, .012); x.part('calf_' + d).ball((c[0], c[1] - r[1] * .62, .452), (.056, .030, .034), shade(STL, .9), None, 14, 7)
def cord(x, dip, col, r=.0022, n=60): return x.chain(1.505, dip, n, r, col, .011)
def pendant(x, p, r, col, set_=BR): M = x.part('spine_03'); M.ball(p + [0, -.004, -r[2]], (r[0] * 1.3, r[1], r[2] * 1.25), set_, None, 12, 7); M.ball(p + [0, -.004 - r[1] * .7, -r[2]], r, col, None, 10, 6)
def g_taviz(x): p = cord(x, .10, (.16, .10, .06, PAINT), .003); x.part('spine_03').box(tuple(p + [0, -.004, -.014]), (.017, .005, .012), SILVER); [nut(x.part('spine_03'), tuple(p + [q * .018, -.004, -.014]), .005, SILVER, 6) for q in (-1, 1)]
def g_rudraksha(x): p = x.chain(1.505, .20, 60, .0065, lambda j: shade((.20, .07, .03, PAINT), .8 + .4 * (j % 2)), .013); nut(x.part('spine_03'), tuple(p + [0, -.002, -.020]), (.009, .008, .012), BR); x.part('spine_03').tube([p + [0, -.002, -.03], p + [0, -.004, -.075]], [.003, .008], RED, None, 6)
def g_crucifix(x): p = x.chain(1.505, .15, 70, .0025, BR); M = x.part('spine_03'); M.box(tuple(p + [0, -.005, -.030]), (.0055, .004, .030), BR); M.box(tuple(p + [0, -.005, -.020]), (.019, .004, .0055), BR); nut(M, tuple(p + [0, -.009, -.020]), .004, RED, 6)
def g_mala(x): [x.chain(1.505, q, n, .0052, PEARL, .013) for q, n in ((.07, 46), (.13, 56), (.19, 66))]; p = x.chain(1.505, .19, 1, .004, PEARL, .013); pendant(x, p, (.010, .007, .013), RED)
def g_tigerclaw(x):
    p = cord(x, .11, (.20, .11, .06, PAINT), .0032); M = x.part('spine_03'); [M.tube([p + [q * .004, -.004, -.006], p + [q * .024, -.006, -.016], p + [q * .030, -.007, -.036], p + [q * .018, -.007, -.052]], [.008, .008, .006, .001], IVORY, None, 7) for q in (-1, 1)]; nut(M, tuple(p + [0, -.006, -.008]), (.013, .008, .010), BR)
def g_emerald(x): p = x.chain(1.505, .13, 60, .004, lambda j: PEARL if j % 4 else GREEN, .012); pendant(x, p, (.017, .007, .021), GREEN); [nut(x.part('spine_03'), tuple(p + [q * .012, -.003, -.054 + .006 * abs(q)]), .0045, PEARL, 6) for q in (-1, 0, 1)]
def g_pendant(x): p = x.chain(1.505, .12, 60, .0038, BR, .012); pendant(x, p, (.018, .009, .022), (.50, .02, .04, PAINT)); [nut(x.part('spine_03'), tuple(p + [.027 * C(a), -.003, -.022 + .033 * S_(a)]), .004, PEARL, 6) for a in [TAU * k / 10 for k in range(10)]]
def g_diamond(x):
    p = x.chain(1.505, .12, 60, .0040, lambda j: PEARL if j % 3 else BR, .012); M = x.part('spine_03'); M.ball(p + [0, -.004, -.030], (.027, .009, .031), BR, None, 14, 7); M.ball(p + [0, -.010, -.030], (.021, .011, .025), (.95, .97, 1., STEEL), None, 7, 5); [nut(M, tuple(p + [.034 * C(a), -.003, -.030 + .038 * S_(a)]), .0048, RED if k % 3 == 0 else PEARL, 6) for k, a in enumerate([TAU * k / 12 for k in range(12)])]
def g_turquoise(x): p = cord(x, .10, (.35, .30, .24, PAINT), .003); M = x.part('spine_03'); [M.ball(p + [q * .024, -.004, -.014 + .008 * abs(q)], (.013, .006, .011), BR, None, 8, 5) or M.ball(p + [q * .024, -.009, -.014 + .008 * abs(q)], (.009, .004, .0075), (.05, .42, .42, PAINT), None, 8, 5) for q in (-1, 0, 1)]
def g_dancer(x):
    g_jutti(x)
    for s, d in SIDES:
        for z in (.125, .150, .175): c, rr = x.leg(s, z, .020); [nut(x.part('calf_' + d), (c[0] + rr[0] * C(TAU * k / 16 + z * 9), c[1] + rr[1] * S_(TAU * k / 16 + z * 9), z), .0095, BR, 6) for k in range(16)]
def g_kundan(x):
    for q, n, r in ((.030, 26, .008), (.062, 28, .010)): x.chain(1.500, q, n, r, lambda j: BR, .008); x.chain(1.500, q, n, r * .62, lambda j: (GREEN if j % 2 else PEARL), .008 + r * .7)
    x.chain(1.500, .085, 30, .0045, PEARL, .013)
def g_sarpech(x):
    top = np.array((0, .008, 1.813) if not x.fem else (0, -.016, 1.793)); top = np.array([0, -top[1], top[2]]); M = x.part('Head'); at = lambda a, b, c: tuple(top + [a, b, c])
    M.ball(at(0, -.150, .012), (.018, .006, .030), BR, None, 10, 7); M.ball(at(0, -.156, .008), (.010, .004, .014), GREEN, None, 8, 5); M.tube([at(0, -.150, .035), at(0, -.146, .062), at(.010, -.138, .085), at(.024, -.132, .088)], [.010, .010, .006, .003], BR, None, 6); nut(M, at(.027, -.132, .080), (.004, .004, .008), PEARL, 6)
    for q in (-1, 1): [M.ball(at(q * (.024 + .020 * k), -.148 + .007 * k + .004 * k * k, .004 - .004 * k), (.009, .005, .012), BR, None, 7, 5) or M.ball(at(q * (.024 + .020 * k), -.154 + .007 * k + .004 * k * k, .004 - .004 * k), (.005, .003, .006), RED if k % 2 else GREEN, None, 6, 4) for k in range(3)]
def g_ring(x): c = finger(x, 'r', 'ring'); torus(x.part('ring_01_r'), c, .0105, .0028, BR, 0, 10); nut(x.part('ring_01_r'), tuple(c + [0, 0, .013]), (.006, .006, .004), RED, 7)
def g_lampring(x): c = finger(x, 'r', 'ring'); torus(x.part('ring_01_r'), c, .0105, .0028, BR, 0, 10); nut(x.part('ring_01_r'), tuple(c + [0, 0, .013]), (.006, .006, .004), (.95, .42, .05, PAINT), 7)
def g_nath(x):
    face = x.Q[13380 * 0:]; m = (np.abs(x.Q[:13380, 0]) < .02) & (x.Q[:13380, 2] > x.B['Head'][2]); tip = x.Q[:13380][m][np.argmin(x.Q[:13380][m][:, 1])]; M = x.part('Head'); c = tip + [.016, .004, -.018]; torus(M, c, .015, .0014, BR, 1, 14); [nut(M, tuple(c + [.015 * C(a), -.001, .015 * S_(a)]), .0026, PEARL, 6) for a in (-2.2, -1.57, -.9)]; nut(M, tuple(c + [.015 * C(-1.57), -.001, -.021]), .0032, RED, 6)
def g_fur(x):
    M = x.part('spine_03'); rng = np.random.default_rng(2); n = 26; g_ = lambda r: shade((.17, .09, .045, PAINT), .7 + .7 * r); R = []
    for i in range(7):
        t = i / 6; row = []
        for j in range(n):
            a = TAU * j / n - math.pi / 2; z = 1.520 * x.H + .030 * S_(a) - .035 * t; h = x.tree.ray_cast(Vector((0, .022, z - .02)), Vector((C(a), S_(a), 0))); rr = min((h[3] if h[0] else .07), .150) + .012 + .034 * math.sin(math.pi * t) ** .7 + .007 * rng.random(); row.append((rr * C(a), .022 + rr * S_(a), z))
        R.append(row)
    M.grid(R, lambda i, j: g_(rng.random()), flip=True)
    for q in (-1, 1):
        L = []
        for i in range(9): t = i / 8; z = (1.475 - .36 * t) * x.H; cx = q * (.052 - .010 * t); L.append([(lambda h, k_: ((cx + k * .030), (h[0][1] if h[0] else -.10) - .018 - .022 * (1 - k * k) - .006 * rng.random(), z))(x.tree.ray_cast(Vector((cx + k * .030, -1, z)), Vector((0, 1, 0))), 0) for k in (-1, -.5, 0, .5, 1)])
        M.grid(L, lambda i, j: g_(rng.random()), closed=False, flip=False); M.grid(L, lambda i, j: g_(rng.random()), closed=False, flip=True)

if __name__ == '__main__':
    just = os.environ.get('JUST', ''); just = just.split(',') if just else None; only = os.environ.get('ONLY', '')
    for k, fn in list(globals().items()):
        if not callable(fn) or getattr(fn, '__module__', '') != '__main__' or k[1:2] != '_' or just and k not in just: continue
        if k[0] in 'hws' and only != 'worn': thing({'h': 'hat_', 'w': 'arm_', 's': 'shield_'}[k[0]] + k[2:], fn)
        if k[0] == 'g' and only != 'things': [worn(f'worn_{k[2:]}_{sx}', sx, fn) for sx in 'mf']
