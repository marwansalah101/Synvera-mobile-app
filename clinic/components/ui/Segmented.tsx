import React from 'react';
import { Pressable, ScrollView, View } from 'react-native';
import { colors, radius, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { Txt } from './Txt';

export type SegOption<T extends string> = { value: T; label: string };

/** Pill segmented control. Scrolls horizontally when options overflow. */
export function Segmented<T extends string>({
  options,
  value,
  onChange,
  scroll = false,
}: {
  options: SegOption<T>[];
  value: T;
  onChange: (v: T) => void;
  scroll?: boolean;
}) {
  const { isRTL } = useApp();

  const chips = options.map((opt) => {
    const active = opt.value === value;
    return (
      <Pressable
        key={opt.value}
        onPress={() => onChange(opt.value)}
        style={({ pressed }) => [
          {
            paddingVertical: 9,
            paddingHorizontal: 16,
            borderRadius: radius.pill,
            backgroundColor: active ? colors.blue : colors.surface,
            borderWidth: 1,
            borderColor: active ? colors.blue : colors.border,
          },
          pressed && { opacity: 0.85 },
        ]}>
        <Txt variant="caption" weight="semibold" color={active ? '#fff' : colors.slate700}>
          {opt.label}
        </Txt>
      </Pressable>
    );
  });

  if (scroll) {
    return (
      <ScrollView
        horizontal
        showsHorizontalScrollIndicator={false}
        contentContainerStyle={{ gap: space.sm, flexDirection: isRTL ? 'row-reverse' : 'row' }}>
        {chips}
      </ScrollView>
    );
  }

  return <View style={{ flexDirection: isRTL ? 'row-reverse' : 'row', gap: space.sm, flexWrap: 'wrap' }}>{chips}</View>;
}
