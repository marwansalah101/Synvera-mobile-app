import React from 'react';
import { Pressable, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { Ionicons } from '@expo/vector-icons';
import { colors, radius, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { Txt } from './Txt';

export function IconButton({
  name,
  onPress,
  tone = 'default',
}: {
  name: keyof typeof Ionicons.glyphMap;
  onPress?: () => void;
  tone?: 'default' | 'primary';
}) {
  const primary = tone === 'primary';
  return (
    <Pressable
      onPress={onPress}
      hitSlop={8}
      style={({ pressed }) => [
        {
          width: 42,
          height: 42,
          borderRadius: radius.md,
          alignItems: 'center',
          justifyContent: 'center',
          backgroundColor: primary ? colors.blue : colors.surface,
          borderWidth: primary ? 0 : 1,
          borderColor: colors.border,
        },
        pressed && { opacity: 0.85 },
      ]}>
      <Ionicons name={name} size={20} color={primary ? '#fff' : colors.slate700} />
    </Pressable>
  );
}

/**
 * Screen header. `eyebrow` is the small line above the title (greeting / role).
 * `onBack` renders a back chevron that flips with reading direction.
 */
export function TopBar({
  title,
  eyebrow,
  right,
  onBack,
}: {
  title: string;
  eyebrow?: string;
  right?: React.ReactNode;
  onBack?: () => void;
}) {
  const { rowDir, isRTL } = useApp();
  return (
    <View
      style={{
        flexDirection: rowDir,
        alignItems: 'center',
        justifyContent: 'space-between',
        gap: space.md,
        paddingHorizontal: space.lg,
        paddingTop: space.md,
        paddingBottom: space.md,
      }}>
      <View style={{ flexDirection: rowDir, alignItems: 'center', gap: space.md, flex: 1 }}>
        {onBack && <IconButton name={isRTL ? 'chevron-forward' : 'chevron-back'} onPress={onBack} />}
        <View style={{ flex: 1 }}>
          {eyebrow && (
            <Txt variant="caption" color={colors.slate500} style={{ marginBottom: 2 }}>
              {eyebrow}
            </Txt>
          )}
          <Txt variant="h2">{title}</Txt>
        </View>
      </View>
      {right}
    </View>
  );
}
