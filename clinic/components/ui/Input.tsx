import React from 'react';
import { TextInput, TextInputProps, View } from 'react-native';
import { colors, radius, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { Txt } from './Txt';

type Props = TextInputProps & { label?: string };

export function Input({ label, style, ...rest }: Props) {
  const { font, isRTL } = useApp();
  return (
    <View style={{ gap: 6 }}>
      {label && (
        <Txt variant="caption" weight="medium" color={colors.slate700}>
          {label}
        </Txt>
      )}
      <TextInput
        placeholderTextColor={colors.slate300}
        style={[
          {
            backgroundColor: colors.surface,
            borderWidth: 1,
            borderColor: colors.border,
            borderRadius: radius.md,
            paddingVertical: space.md,
            paddingHorizontal: space.lg,
            fontFamily: font('regular'),
            fontSize: 15,
            color: colors.ink,
            textAlign: isRTL ? 'right' : 'left',
            writingDirection: isRTL ? 'rtl' : 'ltr',
          },
          style,
        ]}
        {...rest}
      />
    </View>
  );
}
