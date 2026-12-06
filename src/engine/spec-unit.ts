// The unit of a bench row's measured number, by what is measured (never by the words of the row's name). A time is s, a count has none.
import type { BenchSpec, MetricName } from '../sim/bench/types';

/** The row's unit: 'V', 'A', 'W' for a level or an amplitude measure of that probe, 's' for a time, 'Hz', 'J', '%', or 'count'. */
export function specUnit(x: BenchSpec): string | undefined {
  const quantity = (probe: string): string => ({ i: 'A', p: 'W', v: 'V' } as Record<string, string>)[probe.trim().toLowerCase()[0] ?? 'v'] ?? 'V';
  switch (x.kind) {
    case 'level': case 'band': return quantity(x.probe);
    case 'metric': return metricUnit(x.metric, x.probe);
    default: return undefined;
  }
}
function metricUnit(m: MetricName, probe: string): string {
  switch (m) {
    case 'crossingTime': case 'riseTime': case 'fallTime': case 'settlingTime': return 's';
    case 'freq': return 'Hz';
    case 'energy': return 'J';
    case 'thd': case 'duty': case 'overshoot': return '%';
    case 'crossingCount': return 'count';
    default: return ({ i: 'A', p: 'W', v: 'V' } as Record<string, string>)[probe.trim().toLowerCase()[0] ?? 'v'] ?? 'V';
  }
}
