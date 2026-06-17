import React from 'react';
import { Text, TextProps, TextStyle } from 'react-native';
import { colors, type } from '@/constants/theme';
import { useApp } from '@/context/AppContext';

type Variant = keyof typeof type;
type Weight = 'regular' | 'medium' | 'semibold' | 'bold';

const defaultWeight: Record<Variant, Weight> = {
  display: 'bold',
  h1: 'bold',
  h2: 'bold',
  h3: 'semibold',
  bodyL: 'regular',
  body: 'regular',
  caption: 'medium',
  micro: 'semibold',
};

type Props = TextProps & {
  variant?: Variant;
  weight?: Weight;
  color?: string;
  center?: boolean;
  /** Tabular figures for money/counts/times. */
  tabular?: boolean;
  /** Override automatic reading-order alignment. */
  align?: TextStyle['textAlign'];
};

export function Txt({
  variant = 'body',
  weight,
  color = colors.ink,
  center,
  tabular,
  align,
  style,
  children,
  ...rest
}: Props) {
  const { font, isRTL } = useApp();
  const spec = type[variant];
  const w = weight ?? defaultWeight[variant];

  const base: TextStyle = {
    fontFamily: font(w),
    fontSize: spec.fontSize,
    lineHeight: spec.lineHeight,
    color,
    textAlign: center ? 'center' : align ?? (isRTL ? 'right' : 'left'),
    writingDirection: isRTL ? 'rtl' : 'ltr',
  };
  if ('letterSpacing' in spec) base.letterSpacing = (spec as any).letterSpacing;
  if ('textTransform' in spec) base.textTransform = (spec as any).textTransform;
  if (tabular) base.fontVariant = ['tabular-nums'];

  return (
    <Text style={[base, style]} {...rest}>
      {children}
    </Text>
  );
}
