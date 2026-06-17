import React from 'react';
import { Pressable, View } from 'react-native';
import { LinearGradient } from 'expo-linear-gradient';
import { colors, radius, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { Txt } from './Txt';
import { Pill } from './Pill';

export function QueueRow({
  time,
  name,
  reason,
  active = false,
  statusLabel,
  onPress,
}: {
  time: string;
  name: string;
  reason: string;
  active?: boolean;
  statusLabel?: string;
  onPress?: () => void;
}) {
  const { rowDir } = useApp();

  const inner = (
    <View style={{ flexDirection: rowDir, alignItems: 'center', gap: space.md }}>
      <Txt variant="caption" tabular color={colors.slate500} style={{ width: 48 }}>
        {time}
      </Txt>
      <View style={{ flex: 1 }}>
        <Txt variant="body" weight="semibold">
          {name}
        </Txt>
        <Txt variant="caption" color={colors.slate500} style={{ marginTop: 2 }}>
          {reason}
        </Txt>
      </View>
      {active && statusLabel ? <Pill label={statusLabel} tone="chronic" /> : null}
    </View>
  );

  const radiusStyle = { borderRadius: radius.md };

  return (
    <Pressable onPress={onPress} style={({ pressed }) => [{ marginBottom: space.sm }, pressed && { opacity: 0.85 }]}>
      {active ? (
        <LinearGradient
          colors={[colors.blueTint, colors.surface]}
          start={{ x: 0, y: 0 }}
          end={{ x: 0, y: 1 }}
          style={[radiusStyle, { borderWidth: 1, borderColor: colors.blue, padding: space.md }]}>
          {inner}
        </LinearGradient>
      ) : (
        <View
          style={[
            radiusStyle,
            { backgroundColor: colors.surface, borderWidth: 1, borderColor: colors.border, padding: space.md },
          ]}>
          {inner}
        </View>
      )}
    </Pressable>
  );
}
