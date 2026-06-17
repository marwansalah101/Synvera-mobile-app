import React from 'react';
import { View } from 'react-native';
import { colors } from '@/constants/theme';
import { Txt } from './Txt';

/** Initials avatar — calm, no photos. Tinted blue, or navy on dark surfaces. */
export function Avatar({
  name,
  size = 44,
  onDark = false,
}: {
  name: string;
  size?: number;
  onDark?: boolean;
}) {
  const initials = name
    .replace(/^(Dr\.|د\.)\s*/i, '')
    .trim()
    .split(/\s+/)
    .slice(0, 2)
    .map((p) => p[0])
    .join('')
    .toUpperCase();

  return (
    <View
      style={{
        width: size,
        height: size,
        borderRadius: size / 2,
        alignItems: 'center',
        justifyContent: 'center',
        backgroundColor: onDark ? 'rgba(255,255,255,0.12)' : colors.blueTint,
      }}>
      <Txt
        weight="bold"
        color={onDark ? '#FFFFFF' : colors.blue}
        style={{ fontSize: size * 0.36, lineHeight: size * 0.42 }}>
        {initials}
      </Txt>
    </View>
  );
}
