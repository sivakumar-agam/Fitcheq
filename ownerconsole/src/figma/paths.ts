/** Icon paths copied from the Figma prototype (24x24 grid, stroke icons). */
export const paths = {
  logo: 'M3 10v4m3-7v10m3-8v6m3-10v14m3-10v6m3-8v10m3-7v4',
  home: 'm3 10 9-7 9 7v10H3z', users: 'M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2m20 0v-2a4 4 0 0 0-3-4m-4-12a4 4 0 0 1 0 8M13 7a4 4 0 1 1-8 0 4 4 0 0 1 8 0Z',
  line: 'M3 3v17h18M7 15l4-4 4 2 6-7', bars: 'M3 20h18M6 16v-4m6 4V4m6 12V8', star: 'm12 3 2.8 5.7 6.2.9-4.5 4.4 1.1 6.2-5.6-3-5.6 3 1.1-6.2L3 9.6l6.2-.9z',
  receipt: 'M6 3h12v18l-3-2-3 2-3-2-3 2zm3 5h6m-6 4h6', building: 'M3 21h18M5 21V8l7-5 7 5v13m-9 0v-6h4v6M9 10h.01m6 0h.01', clock: 'M12 8v4l3 2m6-2a9 9 0 1 1-18 0 9 9 0 0 1 18 0Z',
  diet: 'M12 7c-4-3-9-1-9 4 0 6 4 10 6 10l3-1 3 1c2 0 6-4 6-10 0-5-5-7-9-4Zm0 0c0-3 2-4 4-5', plus: 'M12 5v14M5 12h14',
  menu: 'M4 6h16M4 12h16M4 18h16', right: 'm9 18 6-6-6-6', down: 'm6 9 6 6 6-6', calendar: 'M4 6h16v15H4zM4 10h16M8 3v5m8-5v5',
  grid: 'M3 3h7v7H3zm11 0h7v7h-7zM3 14h7v7H3zm11 0h7v7h-7z', wallet: 'M20 8V5H5a2 2 0 0 0-2 2v12h17v-4m-17-7h18v7h-6a3.5 3.5 0 0 1 0-7m1 3.5h.01',
  alert: 'M12 8v4m0 4h.01M10.3 4.5 3 18a1 1 0 0 0 .9 1.5h16.2A1 1 0 0 0 21 18L13.7 4.5a2 2 0 0 0-3.4 0Z', renew: 'M20 7v5h-5M4 17v-5h5m-4.2-2A8 8 0 0 1 19 7l1 5M4 12l1 5a8 8 0 0 0 14.2-3',
  chat: 'M20 11.5a8 8 0 0 1-8 8 9 9 0 0 1-3.4-.7L4 20l1.1-4A8 8 0 1 1 20 11.5Z', logout: 'M10 17l-5-5 5-5m-5 5h11m-3-9h7v18h-7', close: 'm6 6 12 12M18 6 6 18', check: 'm5 12 4 4L19 6',
  search: 'M20 20l-4-4m2-5a7 7 0 1 1-14 0 7 7 0 0 1 14 0Z',
  phone: 'M7 3H4a1 1 0 0 0-1 1c0 9.4 7.6 17 17 17a1 1 0 0 0 1-1v-3l-5-2-2 2a13 13 0 0 1-7-7l2-2-2-5Z',
} as const
export type IconName = keyof typeof paths
