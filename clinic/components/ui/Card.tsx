import React from 'react';
import { View, ViewStyle } from 'react-native';
import { colors, radius, shadow, space } from '@/constants/theme';

/** Default surface: flat with a hairline border. Depth by restraint. */
export function Card({
  children,
  style,
  padded = true,
}: {
  children: React.ReactNode;
  style?: ViewStyle;
  padded?: boolean;
}) {
  return (
    <View
      style={[
        {
          backgroundColor: colors.surface,
          borderRadius: radius.lg,
          borderWidth: 1,
          borderColor: colors.border,
          padding: padded ? space.lg : 0,
          ...shadow.e1,
        },
        style,
      ]}>
      {children}
    </View>
  );
}
