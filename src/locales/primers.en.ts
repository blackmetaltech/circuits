// Concept cards, chapters 1 to 6: text shared by all cards (flags, axis names, marks). Per-chapter text: primers.ch1.en.ts ... primers.ch6.en.ts.
// Keys: primers.card.<card id>.title, primers.<pic>.title / .text / .formula, primers.ctl.<pic>.<control>, primers.out.<pic>.<readout>, primers.flag.<id>,
// primers.axis.<id>, primers.mark.<id>. Plain words in `text`; symbols only in `.formula`. `{name}` is a value the engine fills.
import { primersCh1En } from './primers.ch1.en';
import { primersCh2En } from './primers.ch2.en';
import { primersCh3En } from './primers.ch3.en';
import { primersCh4En } from './primers.ch4.en';
import { primersCh5En } from './primers.ch5.en';
import { primersCh6En } from './primers.ch6.en';

export const primersEn: Record<string, string> = {
  ...primersCh1En, ...primersCh2En, ...primersCh3En, ...primersCh4En, ...primersCh5En, ...primersCh6En,
  'primers.flag.over_rating': 'Over its rating',
  'primers.flag.burns': 'It burns',
  'primers.flag.saturated': 'Fully on',
  'primers.flag.clipped': 'Output clipped',
};
