"""The game's sail curve (sail_model.gd + sail_default.tres on physics/tail-fix), untwisted (q = 0),
against the papers' readings (read off the figures by eye, about +-0.03)."""
import math
luff, area, camber = 5.22, 8.0, 0.07
AR = luff * luff / area
slope = 2 * math.pi * AR / (AR + 2) * 1.0          # per rad
a0 = -math.radians(28.0 * camber)
lin_end, peak, stall_end, deep = 12.0, 18.0, 25.0, 45.0
gain, retention, deep_cl = 0.15, 0.85, 0.5
cd0, e, endplate = 0.04, 0.75, 1.4
sep_start, sep_span, sep_gain, form_gain, cd_max = 15.0, 30.0, 0.5, 1.2, 1.3

def cl(a):
    cl_lin_end = slope * (math.radians(lin_end) - a0)
    clmax = cl_lin_end + gain
    if a < lin_end: v = slope * (math.radians(a) - a0)
    elif a < peak: v = cl_lin_end + gain * (a - lin_end) / (peak - lin_end)
    elif a < stall_end: v = clmax + (retention * clmax - clmax) * (a - peak) / (stall_end - peak)
    elif a < deep: v = retention * clmax + (deep_cl - retention * clmax) * (a - stall_end) / (deep - stall_end)
    else: v = deep_cl * math.cos(math.radians(a - deep))
    return v * (a / 2.0 if a < 2.0 else 1.0)

def cd(a):
    c = cl(a)
    ind = c * c / (math.pi * AR * endplate * e)
    sep = sep_gain * ((a - sep_start) / sep_span) ** 2 if a > sep_start else 0.0
    form = form_gain * math.sin(math.radians(a)) if a > deep else 0.0
    return min(cd0 + ind + sep + form, cd_max)

# Readings: Mok 2023 Fig. 10 (rigid 1:4, Re 3.7e5, rig-back 16.5 deg) and Hou 2024 Fig. 9 (CFD, sailing conditions)
mok = {6: (0.60, 0.10), 9: (0.82, 0.13), 12: (1.02, 0.18), 15: (1.17, 0.27), 18: (1.21, 0.33), 22: (1.15, 0.40),
       28: (1.03, 0.50), 38: (0.96, 0.68), 53: (0.90, 1.10)}
hou = {6: (0.45, 0.09), 9: (0.63, 0.11), 12: (0.81, 0.15), 15: (0.97, 0.20), 18: (1.09, 0.27), 22: (1.17, 0.38),
       28: (1.10, 0.47), 38: (0.90, 0.63), 53: (0.73, 0.90)}
print(f"slope {math.degrees(1)*0+slope*math.pi/180:.4f}/deg  zero-lift {math.degrees(a0):.2f} deg  AR {AR:.2f}")
print(" a   game CL  CD   L/D  |F| |  Mok CL  CD  L/D  |F| |  Hou CL  CD  L/D  |F|")
for a in sorted(mok):
    g = (cl(a), cd(a)); m = mok[a]; h = hou[a]
    f = lambda p: f"{p[0]:5.2f} {p[1]:5.2f} {p[0]/p[1]:4.1f} {math.hypot(*p):4.2f}"
    print(f"{a:3d}  {f(g)} | {f(m)} | {f(h)}")
best = max(range(1, 30), key=lambda a: cl(a) / cd(a))
print(f"game best L/D {cl(best)/cd(best):.1f} at {best} deg")
