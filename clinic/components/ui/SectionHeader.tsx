import React from 'react';
import { Pressable, View } from 'react-native';
import { colors, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { Txt } from './Txt';

export function SectionHeader({
  title,
  actionLabel,
  onAction,
}: {
  title: string;
  actionLabel?: string;
  onAction?: () => void;
}) {
  const { rowDir } = useApp();
  return (
    <View
      style={{
        flexDirection: rowDir,
        alignItems: 'center',
        justifyContent: 'space-between',
        marginBottom: space.md,
        marginTop: space.xl,
      }}>
      <Txt variant="h3">{title}</Txt>
      {actionLabel && (
        <Pressable onPress={onAction} hitSlop={8}>
          <Txt variant="caption" weight="semibold" color={colors.blue}>
            {actionLabel}
          </Txt>
        </Pressable>
      )}
    </View>
  );
}
