import React, { createContext, useCallback, useContext, useMemo, useState } from 'react';
import { fonts } from '@/constants/theme';
import { Role } from '@/constants/data';
import { Bi, Lang, strings, StringKey } from '@/i18n/strings';

type FontWeight = 'regular' | 'medium' | 'semibold' | 'bold';

type AppState = {
  lang: Lang;
  role: Role;
  isRTL: boolean;
  /** flexDirection for rows that should follow reading order. */
  rowDir: 'row' | 'row-reverse';
  /** textAlign that follows reading order ('right' for Arabic). */
  textStart: 'left' | 'right';
  textEnd: 'left' | 'right';
  setLang: (l: Lang) => void;
  setRole: (r: Role) => void;
  toggleLang: () => void;
  /** Translate a UI string key, with optional {placeholder} interpolation. */
  t: (key: StringKey, vars?: Record<string, string | number>) => string;
  /** Resolve a bilingual data value to the current language. */
  bi: (value: Bi) => string;
  /** Font family for the current language + weight. */
  font: (weight?: FontWeight) => string;
};

const AppContext = createContext<AppState | null>(null);

const latin: Record<FontWeight, string> = {
  regular: fonts.regular,
  medium: fonts.medium,
  semibold: fonts.semibold,
  bold: fonts.bold,
};
const arabic: Record<FontWeight, string> = {
  regular: fonts.arRegular,
  medium: fonts.arMedium,
  semibold: fonts.arSemibold,
  bold: fonts.arBold,
};

export function AppProvider({ children }: { children: React.ReactNode }) {
  // Arabic-first: the app opens in Arabic. Doctor is the richest default role.
  const [lang, setLang] = useState<Lang>('ar');
  const [role, setRole] = useState<Role>('doctor');

  const isRTL = lang === 'ar';

  const t = useCallback(
    (key: StringKey, vars?: Record<string, string | number>) => {
      let out: string = strings[key][lang];
      if (vars) {
        for (const [k, v] of Object.entries(vars)) {
          out = out.replace(`{${k}}`, String(v));
        }
      }
      return out;
    },
    [lang]
  );

  const bi = useCallback((value: Bi) => value[lang], [lang]);

  const font = useCallback(
    (weight: FontWeight = 'regular') => (isRTL ? arabic[weight] : latin[weight]),
    [isRTL]
  );

  const value = useMemo<AppState>(
    () => ({
      lang,
      role,
      isRTL,
      rowDir: isRTL ? 'row-reverse' : 'row',
      textStart: isRTL ? 'right' : 'left',
      textEnd: isRTL ? 'left' : 'right',
      setLang,
      setRole,
      toggleLang: () => setLang((l) => (l === 'ar' ? 'en' : 'ar')),
      t,
      bi,
      font,
    }),
    [lang, role, isRTL, t, bi, font]
  );

  return <AppContext.Provider value={value}>{children}</AppContext.Provider>;
}

export function useApp() {
  const ctx = useContext(AppContext);
  if (!ctx) throw new Error('useApp must be used inside AppProvider');
  return ctx;
}
