/**
 * Medaar design tokens — the single source of truth for the mobile app.
 * Mirrors docs/medaar-design-system.html. Never hardcode these values in screens.
 */

export const colors = {
  // Brand
  navy: '#0F2D5A',
  blue: '#1565D8',
  blueHover: '#1453B5',
  blueTint: '#DBEAFE',
  gold: '#C9860A',

  // Neutrals
  ink: '#0F172A',
  slate700: '#334155',
  slate500: '#64748B',
  slate300: '#CBD5E1',
  border: '#E2E8F0',
  surface: '#FFFFFF',
  bg: '#F8FAFC',

  // Semantic
  success: '#16A34A',
  successTint: '#DCFCE7',
  danger: '#DC2626',
  dangerTint: '#FEE2E2',
  warning: '#D97706',
  warningTint: '#FEF3C7',

  // On-navy helpers (used inside the patient card / nav surfaces)
  onNavy: '#FFFFFF',
  onNavyMuted: '#9DBBE8',
  onNavyFaint: '#7FA0CC',
} as const;

export const space = {
  xs: 4,
  sm: 8,
  md: 12,
  lg: 16,
  xl: 24,
  xxl: 32,
  xxxl: 48,
  huge: 64,
} as const;

export const radius = {
  sm: 6,
  md: 10,
  lg: 14,
  xl: 18,
  pill: 999,
} as const;

/** Type scale from the design system. Use with the font families below. */
export const type = {
  display: { fontSize: 34, lineHeight: 40, fontWeight: '700' as const },
  h1: { fontSize: 28, lineHeight: 34, fontWeight: '700' as const },
  h2: { fontSize: 22, lineHeight: 28, fontWeight: '700' as const },
  h3: { fontSize: 18, lineHeight: 24, fontWeight: '600' as const },
  bodyL: { fontSize: 17, lineHeight: 26, fontWeight: '400' as const },
  body: { fontSize: 15, lineHeight: 22, fontWeight: '400' as const },
  caption: { fontSize: 13, lineHeight: 18, fontWeight: '500' as const },
  micro: {
    fontSize: 12,
    lineHeight: 16,
    fontWeight: '600' as const,
    letterSpacing: 0.8,
    textTransform: 'uppercase' as const,
  },
} as const;

/** Font family names registered in app/_layout.tsx via expo-font. */
export const fonts = {
  // Latin (DM Sans)
  regular: 'DMSans_400Regular',
  medium: 'DMSans_500Medium',
  semibold: 'DMSans_600SemiBold',
  bold: 'DMSans_700Bold',
  // Arabic (Noto Sans Arabic)
  arRegular: 'NotoSansArabic_400Regular',
  arMedium: 'NotoSansArabic_500Medium',
  arSemibold: 'NotoSansArabic_600SemiBold',
  arBold: 'NotoSansArabic_700Bold',
} as const;

/**
 * Elevation. Depth comes from restraint — almost everything is flat with a
 * hairline border. Only the patient card (e3) truly lifts off the page.
 */
export const shadow = {
  e1: {
    shadowColor: '#0F172A',
    shadowOffset: { width: 0, height: 1 },
    shadowOpacity: 0.06,
    shadowRadius: 3,
    elevation: 1,
  },
  e2: {
    shadowColor: '#0F172A',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.08,
    shadowRadius: 12,
    elevation: 4,
  },
  e3: {
    shadowColor: '#0F2D5A',
    shadowOffset: { width: 0, height: 12 },
    shadowOpacity: 0.22,
    shadowRadius: 28,
    elevation: 12,
  },
} as const;
