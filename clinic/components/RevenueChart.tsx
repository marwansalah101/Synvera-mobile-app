import React from 'react';
import { View } from 'react-native';
import { colors, radius, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { Bi } from '@/i18n/strings';
import { Txt } from './ui/Txt';

/** Restrained 6-month bar chart. Latest month gets solid blue; the rest tint. */
export function RevenueChart({ data }: { data: { month: Bi; value: number }[] }) {
  const { bi } = useApp();
  const max = Math.max(...data.map((d) => d.value));
  const chartH = 120;

  return (
    <View style={{ flexDirection: 'row', alignItems: 'flex-end', justifyContent: 'space-between', gap: space.sm }}>
      {data.map((d, i) => {
        const isLast = i === data.length - 1;
        return (
          <View key={i} style={{ flex: 1, alignItems: 'center', gap: space.sm }}>
            <View style={{ height: chartH, justifyContent: 'flex-end', alignSelf: 'stretch' }}>
              <View
                style={{
                  height: Math.max(8, (d.value / max) * chartH),
                  borderRadius: radius.sm,
                  backgroundColor: isLast ? colors.blue : colors.blueTint,
                }}
              />
            </View>
            <Txt variant="caption" color={isLast ? colors.ink : colors.slate500} weight={isLast ? 'semibold' : 'medium'}>
              {bi(d.month)}
            </Txt>
          </View>
        );
      })}
    </View>
  );
}
