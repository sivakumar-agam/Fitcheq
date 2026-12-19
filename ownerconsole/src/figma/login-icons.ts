/** Icon paths used by the sign-in card (copied from the prototype's LoginForm). */
export const loginIcons = {
  phone: 'M7 2h10a2 2 0 0 1 2 2v16a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2Zm4 17h2',
  mail: 'M4 6h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1Zm-1 1.5 9 6.5 9-6.5',
  lock: 'M6 10h12a2 2 0 0 1 2 2v7a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2v-7a2 2 0 0 1 2-2Zm2 0V6a4 4 0 1 1 8 0v4m-4 4v3',
  eye: 'M2 12s3.5-6 10-6 10 6 10 6-3.5 6-10 6S2 12 2 12Zm13 0a3 3 0 1 1-6 0 3 3 0 0 1 6 0Z',
  hide: 'm3 3 18 18M10 6c7-1 12 6 12 6a17 17 0 0 1-4 4m-3 2C7 20 2 12 2 12a15 15 0 0 1 4-4',
  arrow: 'M5 12h14m-6-6 6 6-6 6',
  building: 'M3 21h18M5 21V8l7-5 7 5v13m-9 0v-6h4v6M9 10h.01m6 0h.01',
  right: 'm9 18 6-6-6-6',
  check: 'm5 12 4 4L19 6',
  key: 'M15 7a4 4 0 1 1-3.9 4.9L3 20v-3l2-2h2v-2l2-2 2.1-.1A4 4 0 0 1 15 7Zm1.5 1.5h.01',
} as const
export type LoginIconName = keyof typeof loginIcons
