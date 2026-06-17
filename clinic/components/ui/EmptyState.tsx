import React from 'react';
import { View } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { colors, space } from '@/constants/theme';
import { Txt } from './Txt';

export function EmptyState({
  icon = 'folder-open-outline',
  message,
}: {
  icon?: keyof typeof Ionicons.glyphMap;
  message: string;
}) {
  return (
    <View style={{ alignItems: 'center', paddingVertical: space.huge, gap: space.md }}>
      <View
        style={{
          width: 64,
          height: 64,
          borderRadius: 32,
          alignItems: 'center',
          justifyContent: 'center',
          backgroundColor: colors.blueTint,
        }}>
        <Ionicons name={icon} size={28} color={colors.blue} />
      </View>
      <Txt variant="body" color={colors.slate500} center style={{ maxWidth: 260 }}>
        {message}
      </Txt>
    </View>
  );
}
