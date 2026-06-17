import React from 'react';
import { ScrollView, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { colors, space } from '@/constants/theme';

/**
 * Standard screen shell: app background, safe-area top padding, and a scroll
 * body with comfortable horizontal gutters and room above the tab bar.
 */
export function Screen({
  children,
  scroll = true,
  header,
}: {
  children: React.ReactNode;
  scroll?: boolean;
  header?: React.ReactNode;
}) {
  const insets = useSafeAreaInsets();

  const body = (
    <View style={{ paddingHorizontal: space.lg, paddingBottom: space.huge + insets.bottom }}>{children}</View>
  );

  return (
    <View style={{ flex: 1, backgroundColor: colors.bg, paddingTop: insets.top }}>
      {header}
      {scroll ? (
        <ScrollView showsVerticalScrollIndicator={false} contentContainerStyle={{ flexGrow: 1 }}>
          {body}
        </ScrollView>
      ) : (
        <View style={{ flex: 1 }}>{body}</View>
      )}
    </View>
  );
}
