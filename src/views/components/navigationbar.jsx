import { View, TouchableOpacity, Text, StyleSheet } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { Ionicons } from '@expo/vector-icons';
import { colors, fontSize, spacing } from '../../theme';

const TAB_CONFIG = [
  { name: 'Dashboard', icon: 'grid-outline', iconActive: 'grid', label: 'Dashboard' },
  { name: 'Patients', icon: 'people-outline', iconActive: 'people', label: 'Patients' },
  { name: 'Appointments', icon: 'calendar-outline', iconActive: 'calendar', label: 'Schedule' },
  { name: 'Billing', icon: 'receipt-outline', iconActive: 'receipt', label: 'Billing' },
  { name: 'Settings', icon: 'settings-outline', iconActive: 'settings', label: 'Settings' },
];

export default function NavigationBar({ state, descriptors, navigation }) {
  const insets = useSafeAreaInsets();

  return (
    <View style={[styles.container, { paddingBottom: insets.bottom || spacing.sm }]}>
      {state.routes.map((route, index) => {
        const isActive = state.index === index;
        const config = TAB_CONFIG.find((t) => t.name === route.name) ?? TAB_CONFIG[0];

        const onPress = () => {
          const event = navigation.emit({ type: 'tabPress', target: route.key, canPreventDefault: true });
          if (!isActive && !event.defaultPrevented) {
            navigation.navigate(route.name);
          }
        };

        return (
          <TouchableOpacity
            key={route.key}
            style={styles.tab}
            onPress={onPress}
            activeOpacity={0.7}
            accessibilityRole="button"
            accessibilityState={isActive ? { selected: true } : {}}
            accessibilityLabel={descriptors[route.key].options.tabBarAccessibilityLabel}
          >
            <Ionicons
              name={isActive ? config.iconActive : config.icon}
              size={22}
              color={isActive ? colors.primary600 : colors.textMuted}
            />
            <Text style={[styles.label, isActive && styles.labelActive]}>
              {config.label}
            </Text>
            {isActive && <View style={styles.indicator} />}
          </TouchableOpacity>
        );
      })}
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flexDirection: 'row',
    backgroundColor: colors.white,
    borderTopWidth: 1,
    borderTopColor: colors.border,
    paddingTop: spacing.sm,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: -2 },
    shadowOpacity: 0.06,
    shadowRadius: 8,
    elevation: 8,
  },
  tab: {
    flex: 1,
    alignItems: 'center',
    gap: 3,
    position: 'relative',
  },
  label: {
    fontSize: fontSize.xs,
    color: colors.textMuted,
    fontWeight: '500',
  },
  labelActive: {
    color: colors.primary600,
    fontWeight: '600',
  },
  indicator: {
    position: 'absolute',
    top: -spacing.sm,
    width: 28,
    height: 3,
    borderRadius: 2,
    backgroundColor: colors.primary600,
  },
});
