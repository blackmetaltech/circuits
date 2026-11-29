// Chapter 9 "Repairs" parts (docs/API-REPAIRS.md): the gadgets' own parts that arrive soldered on the board (fixtures) and the one shop part
// the set needs (a 400 V electrolytic). None of these has a datasheet read: every number is a lesson value, derived in the source note, and the
// parts stay Sandbox-only and UNVERIFIED like the rest of the fixtures. No brand appears anywhere.
import { TAU, TAU_R, semiThermal, variant } from './util';
import type { PartDef } from './types';

const FIX = (what: string): string => `UNVERIFIED, GAME-DEFINED level fixture: ${what} No datasheet exists by design; every number is a lesson value (docs/API-REPAIRS.md). `;
const FIX_DOC = (what: string): string => `GAME-DEFINED level fixture, not a datasheet part: ${what}`;
const CUSTOMER_T = { thetaJA: 1, tauS: 15, tMax: 1000, tFail: 2000 };   // the customer's own mechanism is not a part under test: it never warms, warns or smokes

/** R-1: the capstan motor of a portable cassette player, as a DC motor turning against a steady load (tape drag and capstan friction).
 *  At steady speed a constant load torque T needs a constant current I = T / kt, whatever the speed, and the terminal voltage is V = I Ra + ke w.
 *  So the motor is the constant-current load device (CCL: i = I0 clamp(v / 1 V)) with I0 = 80 mA: above 1 V it draws exactly 80 mA, below 1 V it is a
 *  resistor of 1 V / 80 mA = 12.5 ohm, which IS the stalled motor (Ra = 12.5 ohm: the back-EMF is zero when it does not turn). Speed from the terminal
 *  voltage: rpm = (V - I0 Ra) / ke = (V - 1.0 V) / ke, ke = 2.0 V / 2400 rpm: 2400 rpm at 3.00 V. */
export const motorCapstan: PartDef = {
  id: 'motor-capstan', kind: 'LOAD', nameKey: 'part.motor-capstan.name', footprint: 'block2', pins: ['+', '-'],
  variants: [variant('3V', { Vrated: 3 }, CUSTOMER_T)],
  model: { cc: 1, i: 0.08, ton: 0, Ra: 12.5, ke: 2.0 / 2400, rpm: 2400 },
  source: {
    doc: FIX_DOC('the capstan motor of the R-1 cassette player: 80 mA running current, 12.5 ohm armature, 2400 rpm at 3.0 V'), gameFixture: true,
    note: FIX('Typical of small cassette capstan motors (2.4 to 3 V class, 2000 to 2400 rpm, 60 to 150 mA running, 5 to 15 ohm armature): 80 mA, 12.5 ohm and 2400 rpm at 3.0 V are picked inside those ranges, not read. The load torque is taken as constant (no speed-dependent friction).') + TAU_R,
  },
  verified: false, scope: 'sandbox', simplifications: ['part.simplify.motor-capstan-fixture'],
};

/** R-2: the laser diode of a portable CD player's pickup (780 nm class). Electrically a diode: Shockley fit Vf = N Vt ln(I / Is) + I Rs with N 2, Rs 3 ohm
 *  and Is 6.7e-17 A gives 1.90 V at 45 mA (780 nm parts: 1.8 to 2.3 V). Light: nothing below the threshold Ith = 30 mA, then slope 0.333 mW/mA:
 *  5.0 mW at 45 mA. The disc reads with 3.3 to 6.7 mW, so the laser current must sit in 40 to 50 mA. IFAV 55 mA is the pickup's limit here (about 8 mW,
 *  where the facet starts to burn); VRRM 2 V is the usual laser-diode reverse limit. */
export const laserCd: PartDef = {
  id: 'laser-cd', kind: 'D', nameKey: 'part.laser-cd.name', footprint: 'block2', pins: ['A', 'K'],
  variants: [variant('780nm', { IFAV: 0.055, VRRM: 2 }, semiThermal(100, 60, TAU.led))],
  model: { Is: 6.7e-17, N: 2, Rs: 3, Ith: 0.03, slope: 0.333, Pnom: 0.005, Inom: 0.045 },
  source: {
    doc: FIX_DOC('the 780 nm laser diode of the R-2 CD pickup: threshold 30 mA, 5 mW at 45 mA, 1.9 V'), gameFixture: true,
    note: FIX('Typical 780 nm CD laser numbers (threshold 25 to 40 mA, 3 to 5 mW at 40 to 60 mA, 1.8 to 2.3 V, reverse limit about 2 V) picked inside those ranges, not read. A pickup on a bench holds its light steady with a monitor photodiode (automatic power control); here the current source alone sets it.') + TAU_R,
  },
  verified: false, scope: 'sandbox', simplifications: ['part.simplify.laser-fixture'],
};

/** R-3: the picture tube of a 14-inch class colour television, seen as what matters for safety: the capacitor between the anode (inner coating) and the
 *  earthed outer coating, about 2 nF, charged to the 25 kV the flyback gives. Stored energy 0.5 C V^2 = 0.625 J. The glass leaks: 1e13 ohm, a time
 *  constant of 2e4 s (about 5.5 hours), which is why a tube can still bite the next day. */
export const crtTube: PartDef = {
  id: 'crt-tube', kind: 'C', nameKey: 'part.crt-tube.name', footprint: 'block2', pins: ['+', '-'],
  variants: [variant('14in', { Vrated: 30000 }, CUSTOMER_T)],
  model: { c: 2e-9, rbleed: 1e13, eht: 25000 },
  source: {
    doc: FIX_DOC('the R-3 picture tube as its anode capacitance: 2 nF at 25 kV, 1e13 ohm leakage'), gameFixture: true,
    note: FIX('Colour tubes of 14 to 25 inches have about 1 to 2.5 nF from anode to outer coating and run at 22 to 27 kV; 2 nF at 25 kV is picked inside those ranges, not read. The leakage is an order of magnitude. Dielectric absorption (a tube recharging a little after it was discharged) is not modelled.') + TAU_R,
  },
  verified: false, scope: 'sandbox', simplifications: ['part.simplify.crt-fixture'],
};

/** R-3: the main filter (reservoir) electrolytic of a mains-powered set, 400 V class. Values and prices are game estimates (no datasheet read). A 100 Mohm
 *  leakage stands for a healthy capacitor's own self-discharge (a 220 uF part then keeps its charge for hours: tau = 22 000 s). */
export const capElHv: PartDef = {
  id: 'cap-el-hv', kind: 'CE', nameKey: 'part.cap-el-hv.name', footprint: 'radial2', pins: ['+', '-'],
  values: [22e-6, 47e-6, 100e-6, 150e-6, 220e-6, 330e-6],
  variants: [
    variant('250V', { Vrated: 250, VrevMax: 1 }, semiThermal(25, 105, TAU.electrolytic, { tFail: 125 })),
    variant('400V', { Vrated: 400, VrevMax: 1 }, semiThermal(25, 105, TAU.electrolytic, { tFail: 125 })),
    variant('450V', { Vrated: 450, VrevMax: 1 }, semiThermal(25, 105, TAU.electrolytic, { tFail: 125 })),
  ],
  model: { rbleed: 1e8 }, tolerance: { C: 0.2 },
  source: {
    doc: 'generic 400 V class aluminium electrolytic for mains reservoirs (no datasheet read)',
    note: 'UNVERIFIED: values, ratings and the 100 Mohm self-discharge are generic game numbers for the 250 V, 400 V and 450 V classes; no series datasheet was read. ESR and ripple current are not modelled (as for cap-el). ' + TAU_R,
  },
  verified: false, scope: 'sandbox', simplifications: ['part.simplify.cap-esr'],
};

export const REPAIR_PARTS: PartDef[] = [motorCapstan, laserCd, crtTube, capElHv];
