import React from 'react';
import { Tabs } from 'expo-router';
import { Ionicons } from '@expo/vector-icons';
import { colors } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { Role } from '@/constants/data';

// Which tabs each role sees, per features.md.
const tabsByRole: Record<Role, string[]> = {
  manager: ['index', 'billing', 'settings'],
  doctor: ['index', 'appointments', 'patients', 'settings'],
  reception: ['appointments', 'patients', 'billing', 'settings'],
};

type IconName = keyof typeof Ionicons.glyphMap;

export default function TabLayout() {
  const { role, t, font } = useApp();
  const visible = tabsByRole[role];
  const show = (name: string) => (visible.includes(name) ? undefined : null);

  const icon =
    (name: IconName, active: IconName) =>
    ({ color, focused }: { color: string; focused: boolean }) =>
      <Ionicons name={focused ? active : name} size={23} color={color} />;

  return (
    <Tabs
      screenOptions={{
        headerShown: false,
        tabBarActiveTintColor: colors.blue,
        tabBarInactiveTintColor: colors.slate500,
        tabBarStyle: {
          backgroundColor: colors.surface,
          borderTopColor: colors.border,
          height: 64,
          paddingTop: 8,
          paddingBottom: 10,
        },
        tabBarLabelStyle: { fontFamily: font('medium'), fontSize: 11 },
      }}>
      <Tabs.Screen
        name="index"
        options={{ href: show('index'), title: t('tabDashboard'), tabBarIcon: icon('grid-outline', 'grid') }}
      />
      <Tabs.Screen
        name="appointments"
        options={{ href: show('appointments'), title: t('tabAppointments'), tabBarIcon: icon('calendar-outline', 'calendar') }}
      />
      <Tabs.Screen
        name="patients"
        options={{ href: show('patients'), title: t('tabPatients'), tabBarIcon: icon('people-outline', 'people') }}
      />
      <Tabs.Screen
        name="billing"
        options={{ href: show('billing'), title: t('tabBilling'), tabBarIcon: icon('wallet-outline', 'wallet') }}
      />
      <Tabs.Screen
        name="settings"
        options={{ href: show('settings'), title: t('tabSettings'), tabBarIcon: icon('settings-outline', 'settings') }}
      />
    </Tabs>
  );
}
