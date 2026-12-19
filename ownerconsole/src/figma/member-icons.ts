import { paths } from './paths'

/** The shared icon paths plus the few glyphs the member screens need (copied from the prototype's MemberWorkspace / OnboardingDialog). */
export const memberPaths = {
  ...paths,
  back: 'm14 6-6 6 6 6',
  next: 'm10 6 6 6-6 6',
  chart: 'M3 3v17h18M7 15l4-4 4 2 6-7',
  copy: 'M8 8h12v12H8zM16 4H4v12',
  person: 'M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2m17-13v6m-3-3h6M13 7a4 4 0 1 1-8 0 4 4 0 0 1 8 0Z',
  refresh: 'M20 7v5h-5M4 17v-5h5m-4.2-2A8 8 0 0 1 19 7l1 5M4 12l1 5a8 8 0 0 0 14.2-3',
  info: 'M12 11v5m0-8h.01M22 12a10 10 0 1 1-20 0 10 10 0 0 1 20 0Z',
  arrow: 'M4 12h15m-6-6 6 6-6 6',
  link: 'M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1',
} as const
export type MemberIconName = keyof typeof memberPaths
