// Concept cards for chapters 1 to 6 (query `primer` / `primers`; docs/API-PRIMERS.md). The shapes the engine returns and the Godot cards read.
// Chapter 9's cards (primer.ts) use the same step shape; the fields added here are all optional, so one card view draws every card.

/** What a number measures. One colour per quantity on every card and plot (docs/PRIMERS.md section 1; the names are in `PRIMER_COLOURS`). */
export type Quantity = 'voltage' | 'current' | 'resistance' | 'power' | 'temperature' | 'charge' | 'field' | 'gain' | 'time';

export interface PlotMark { x: number; y: number; label: string }
export interface PlotSeries { label: string; quantity: Quantity; y: number[]; /** Draw on its own vertical scale (numbers on the right edge): a millivolt input beside a volt output. */ ownScale?: boolean }
export interface PrimerPlot {
  xLabel: string; yLabel: string; x: number[]; y: number[]; marks?: PlotMark[];
  /** Name of the main (y) series, drawn at its end like the labels of `more`; set whenever there is more than one curve. */
  label?: string;
  /** Quantities of the axes (colour of the y series; the x axis is drawn in paper). */
  xQuantity?: Quantity; yQuantity?: Quantity;
  /** More series on the same x values (input and output against time). */
  more?: PlotSeries[];
  /** Log-scaled axes. */
  logX?: boolean; logY?: boolean;
}

/** One thing the player varies. `pick`: one of `options`. `range`: min..max in `step` steps (every grid point has a setting). */
export interface DemoControl {
  id: string; label: string; unit: string; quantity: Quantity; kind: 'pick' | 'range';
  options?: number[]; min?: number; max?: number; step?: number; initial: number;
}
/** A number the demo shows for every setting. `values[id]` of each setting holds it. */
export interface DemoReadout { id: string; label: string; unit: string; quantity: Quantity }
/** The engine's answer for one combination of controls (`at`: control id to value; every combination of the controls has one setting). */
export interface DemoSetting {
  at: Record<string, number>;
  /** Readout id to value, from the solver. */
  values: Record<string, number>;
  /** Warnings to show on that setting: key `over_rating`, `burns`, `saturated` ... (text in `labels`). */
  flags?: string[];
  /** A curve that belongs to this setting alone (the plot of the transient, or of the sweep). */
  plot?: PrimerPlot;
}
export interface PrimerDemo {
  controls: DemoControl[]; readouts: DemoReadout[]; settings: DemoSetting[];
  /** Plot shared by every setting (points appear as the player tries them). Absent when each setting has its own plot. */
  plot?: PrimerPlot;
  /** flag id to the words to show. */
  labels?: Record<string, string>;
}

export interface PrimerStep {
  pic: string; title: string; text: string; formula?: string; plot?: PrimerPlot;
  /** Numbers the text quotes, by name (every one from the engine, or a stated rule). */
  values?: Record<string, number>;
  /** What the picture draws: component values and counts, in the units the picture prints (ohms, microfarads, volts, milliamps). */
  params?: Record<string, number | string>;
  /** Quantities this step shows (keys of `PRIMER_COLOURS`). */
  quantities?: Quantity[];
  demo?: PrimerDemo;
}
export interface Primer {
  id: string; title: string; steps: PrimerStep[];
  /** Colour names of the quantities used on this card (a slice of `PRIMER_COLOURS`). */
  colours?: Record<string, string>;
}

/** The colour name of each quantity, as stall style tokens (docs/PRIMERS.md section 1). */
export const PRIMER_COLOURS: Record<Quantity, string> = {
  voltage: 'AMBER', current: 'CYAN', resistance: 'BRASS', power: 'MAGENTA', temperature: 'INK_RED', charge: 'VIOLET', field: 'INK', gain: 'GOLD', time: 'PAPER',
};
/** A card: its id (`c1.loop`), the jobs it opens before, and how to build its steps. */
export interface CardSpec { id: string; build: () => PrimerStep[] }
