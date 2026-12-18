"""
make_ch4_target.py
Physical CH4 absorption signature for the EMIT bands, about 2.25-2.35 um.

Column:     1000 ppb*m, the same unit scale used for CO2 (1000 ppm*m)
Conditions: 1 atm, 296 K, air broadening, Lorentzian line shape
Input:      data/emit_bands.csv   (centre nm, FWHM nm)
Output:     src/ch4_target_physical.csv
"""
import os
import numpy as np
from hapi import db_begin, fetch, getColumns

ROOT  = os.path.dirname(os.path.abspath(__file__))
DATA  = os.path.join(ROOT, 'hitran_data')
BANDS = os.path.join(ROOT, 'data', 'emit_bands.csv')
OUT   = os.path.join(ROOT, 'src', 'ch4_target_physical.csv')

P_ATM, T_K = 1.0, 296.0
PPB_M = 1000.0                         # column enhancement, ppb*m
X_CH4 = PPB_M * 1e-9                   # mole fraction enhancement over 1 m
L_CM  = 100.0

K_B = 1.380649e-23
N_AIR = P_ATM * 101325.0 / (K_B * T_K) * 1e-6     # molecules per cm^3
N_CH4 = X_CH4 * N_AIR

NU_LO, NU_HI = 4250.0, 4450.0                     # cm^-1 (= 2247 to 2353 nm)
GRID, CUT = 0.02, 25.0

db_begin(DATA)
fetch('CH4', 6, 1, NU_LO, NU_HI)
nu, sw, gam = getColumns('CH4', ['nu', 'sw', 'gamma_air'])
nu  = np.asarray(nu, dtype=float)
sw  = np.asarray(sw, dtype=float)
gam = np.asarray(gam, dtype=float) * P_ATM

grid = np.arange(NU_LO, NU_HI + GRID / 2, GRID)
k = np.zeros_like(grid)
for n0, s, g in zip(nu, sw, gam):
    lo = np.searchsorted(grid, n0 - CUT)
    hi = np.searchsorted(grid, n0 + CUT)
    if hi <= lo:
        continue
    x = grid[lo:hi] - n0
    k[lo:hi] += s * N_CH4 * (g / np.pi) / (x * x + g * g)

tau = k * L_CM
T   = np.exp(-tau)
lam = 1e7 / grid
order = np.argsort(lam)
lam, T, tau = lam[order], T[order], tau[order]

bands  = np.loadtxt(BANDS, delimiter=',')
centre = bands[:, 0]
sigma  = bands[:, 1] / 2.3548

Tb = np.full(centre.shape, np.nan)
for i in range(centre.size):
    s = sigma[i]
    m = np.abs(lam - centre[i]) < 4 * s
    if m.sum() < 3:
        continue
    g = np.exp(-0.5 * ((lam[m] - centre[i]) / s) ** 2)
    Tb[i] = np.sum(T[m] * g) / np.sum(g)

depth = 1.0 - Tb
logT  = np.log(Tb)

os.makedirs(os.path.dirname(OUT), exist_ok=True)
np.savetxt(OUT, np.column_stack([centre, Tb, logT, depth]),
           delimiter=',', header='centre_nm,transmittance,log_transmittance,depth',
           comments='', fmt='%.6e')

win = (centre >= 2250) & (centre <= 2350)
print(f'N_CH4 at 1000 ppb, 1 atm: {N_CH4:.3e} molecules/cm^3')
print(f'bands computed: {np.isfinite(Tb).sum()} of {centre.size}')
print(f'bands in 2250-2350 nm window: {win.sum()}')
if np.isfinite(depth[win]).any():
    print(f'band depth, 2250-2350 nm: max {np.nanmax(depth[win]):.3e}, '
          f'mean {np.nanmean(depth[win]):.3e}')
print(f'peak optical depth on the grid: {tau.max():.3e}')
print(f'saved {OUT}')