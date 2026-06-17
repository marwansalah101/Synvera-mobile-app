import React from 'react';
import { Pressable, StyleSheet, View, ViewStyle } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { colors, radius, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { Txt } from './Txt';

type Variant = 'primary' | 'secondary' | 'ghost' | 'gold' | 'danger' | 'line';
type Size = 'md' | 'lg';

type Props = {
  label: string;
  onPress?: () => void;
  variant?: Variant;
  size?: Size;
  icon?: keyof typeof Ionicons.glyphMap;
  fullWidth?: boolean;
  disabled?: boolean;
  style?: ViewStyle;
};

const fg: Record<Variant, string> = {
  primary: '#FFFFFF',
  secondary: colors.slate700,
  ghost: colors.blue,
  gold: '#FFFFFF',
  danger: colors.danger,
  line: '#FFFFFF',
};

export function Button({
  label,
  onPress,
  variant = 'primary',
  size = 'md',
  icon,
  fullWidth,
  disabled,
  style,
}: Props) {
  const { rowDir } = useApp();
  const pad = size === 'lg' ? { paddingVertical: 15, paddingHorizontal: 22 } : { paddingVertical: 12, paddingHorizontal: 18 };

  return (
    <Pressable
      onPress={onPress}
      disabled={disabled}
      style={({ pressed }) => [
        styles.base,
        pad,
        bg(variant),
        fullWidth && { alignSelf: 'stretch' },
        { flexDirection: rowDir },
        pressed && { opacity: 0.85 },
        disabled && { opacity: 0.5 },
        style,
      ]}>
      {icon && <Ionicons name={icon} size={18} color={fg[variant]} />}
      <Txt variant="body" weight="semibold" color={fg[variant]}>
        {label}
      </Txt>
    </Pressable>
  );
}

function bg(variant: Variant): ViewStyle {
  switch (variant) {
    case 'primary':
      return { backgroundColor: colors.blue };
    case 'gold':
      return { backgroundColor: colors.gold };
    case 'secondary':
      return { backgroundColor: colors.surface, borderWidth: 1, borderColor: colors.border };
    case 'ghost':
      return { backgroundColor: 'transparent' };
    case 'danger':
      return { backgroundColor: colors.surface, borderWidth: 1, borderColor: colors.dangerTint };
    case 'line':
      return { backgroundColor: 'rgba(255,255,255,0.10)', borderWidth: 1, borderColor: 'rgba(255,255,255,0.18)' };
  }
}

const styles = StyleSheet.create({
  base: {
    borderRadius: radius.md,
    alignItems: 'center',
    justifyContent: 'center',
    gap: space.sm,
  },
});
