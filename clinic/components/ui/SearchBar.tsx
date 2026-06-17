import React from 'react';
import { TextInput, View } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { colors, radius, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';

export function SearchBar({
  value,
  onChangeText,
  placeholder,
}: {
  value: string;
  onChangeText: (t: string) => void;
  placeholder: string;
}) {
  const { rowDir, isRTL, font } = useApp();
  return (
    <View
      style={{
        flexDirection: rowDir,
        alignItems: 'center',
        gap: space.sm,
        backgroundColor: colors.surface,
        borderWidth: 1,
        borderColor: colors.border,
        borderRadius: radius.md,
        paddingHorizontal: space.md,
        height: 48,
      }}>
      <Ionicons name="search" size={18} color={colors.slate500} />
      <TextInput
        value={value}
        onChangeText={onChangeText}
        placeholder={placeholder}
        placeholderTextColor={colors.slate300}
        style={{
          flex: 1,
          fontFamily: font('regular'),
          fontSize: 15,
          color: colors.ink,
          textAlign: isRTL ? 'right' : 'left',
          writingDirection: isRTL ? 'rtl' : 'ltr',
        }}
      />
    </View>
  );
}
