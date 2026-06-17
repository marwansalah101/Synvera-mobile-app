import React from 'react';
import { View, ViewStyle } from 'react-native';
import { colors, radius } from '@/constants/theme';
import { Txt } from './Txt';

export type PillTone = 'paid' | 'unpaid' | 'chronic' | 'new' | 'danger' | 'neutral';

const tones: Record<PillTone, { bg: string; fg: string }> = {
  paid: { bg: colors.successTint, fg: colors.success },
  unpaid: { bg: colors.warningTint, fg: colors.warning },
  chronic: { bg: colors.blueTint, fg: colors.navy },
  new: { bg: '#F1F5F9', fg: colors.slate700 },
  danger: { bg: colors.dangerTint, fg: colors.danger },
  neutral: { bg: '#F1F5F9', fg: colors.slate700 },
};

export function Pill({ label, tone = 'neutral', style }: { label: string; tone?: PillTone; style?: ViewStyle }) {
  const c = tones[tone];
  return (
    <View
      style={[
        { backgroundColor: c.bg, borderRadius: radius.pill, paddingVertical: 5, paddingHorizontal: 11, alignSelf: 'flex-start' },
        style,
      ]}>
      <Txt variant="caption" weight="semibold" color={c.fg}>
        {label}
      </Txt>
    </View>
  );
}
