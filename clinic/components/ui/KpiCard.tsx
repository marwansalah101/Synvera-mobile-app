import React from 'react';
import { View } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { colors, radius, shadow, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { Txt } from './Txt';

type Tone = 'default' | 'gold' | 'warning' | 'blue';

const valueColor: Record<Tone, string> = {
  default: colors.ink,
  gold: colors.gold,
  warning: colors.warning,
  blue: colors.blue,
};

export function KpiCard({
  label,
  value,
  unit,
  icon,
  tone = 'default',
}: {
  label: string;
  value: string;
  unit?: string;
  icon: keyof typeof Ionicons.glyphMap;
  tone?: Tone;
}) {
  const { rowDir } = useApp();
  return (
    <View
      style={{
        flex: 1,
        backgroundColor: colors.surface,
        borderWidth: 1,
        borderColor: colors.border,
        borderRadius: radius.md,
        padding: space.lg,
        ...shadow.e1,
      }}>
      <View style={{ flexDirection: rowDir, alignItems: 'center', justifyContent: 'space-between' }}>
        <Txt variant="caption" color={colors.slate500}>
          {label}
        </Txt>
        <Ionicons name={icon} size={16} color={colors.slate300} />
      </View>
      <View style={{ flexDirection: rowDir, alignItems: 'baseline', gap: 4, marginTop: space.sm }}>
        <Txt variant="h1" tabular color={valueColor[tone]}>
          {value}
        </Txt>
        {unit && (
          <Txt variant="caption" weight="semibold" color={tone === 'gold' ? colors.gold : colors.slate500}>
            {unit}
          </Txt>
        )}
      </View>
    </View>
  );
}
