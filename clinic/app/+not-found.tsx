import { Link, Stack } from 'expo-router';
import { View } from 'react-native';

import { colors, space } from '@/constants/theme';
import { Txt } from '@/components/ui';

export default function NotFoundScreen() {
  return (
    <>
      <Stack.Screen options={{ title: 'Medaar' }} />
      <View style={{ flex: 1, alignItems: 'center', justifyContent: 'center', padding: space.xl, backgroundColor: colors.bg }}>
        <Txt variant="h2" center>
          This page isn’t here.
        </Txt>
        <Txt variant="body" color={colors.slate500} center style={{ marginTop: space.sm }}>
          The page you opened doesn’t exist. Head back to the home screen.
        </Txt>
        <Link href="/" style={{ marginTop: space.lg }}>
          <Txt variant="body" weight="semibold" color={colors.blue}>
            Go home
          </Txt>
        </Link>
      </View>
    </>
  );
}
