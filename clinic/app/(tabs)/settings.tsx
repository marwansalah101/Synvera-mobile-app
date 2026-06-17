import React, { useState } from 'react';
import { Switch, View } from 'react-native';
import { Ionicons } from '@expo/vector-icons';

import { colors, radius, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { Role, clinic, users } from '@/constants/data';
import { Avatar, Card, Screen, SectionHeader, Segmented, TopBar, Txt } from '@/components/ui';

export default function SettingsScreen() {
  const { t, bi, lang, setLang, role, setRole, rowDir } = useApp();
  const [morningPush, setMorningPush] = useState(true);
  const [reminders, setReminders] = useState(true);

  const me = users[role];

  return (
    <Screen header={<TopBar title={t('tabSettings')} />}>
      {/* Profile */}
      <Card style={{ marginTop: space.sm }}>
        <View style={{ flexDirection: rowDir, alignItems: 'center', gap: space.md }}>
          <Avatar name={bi(me.name)} size={56} />
          <View style={{ flex: 1 }}>
            <Txt variant="h3">{bi(me.name)}</Txt>
            <Txt variant="caption" color={colors.slate500} style={{ marginTop: 2 }}>
              {bi(me.role)} · {bi(clinic.name)}
            </Txt>
          </View>
        </View>
      </Card>

      {/* Language — live toggle, Arabic-first */}
      <SectionHeader title={t('language')} />
      <Segmented
        value={lang}
        onChange={setLang}
        options={[
          { value: 'ar', label: t('arabic') },
          { value: 'en', label: t('english') },
        ]}
      />

      {/* Role — switch to preview each view */}
      <SectionHeader title={t('roleManagement')} />
      <Segmented
        value={role}
        onChange={(r) => setRole(r as Role)}
        options={[
          { value: 'manager', label: t('manager') },
          { value: 'doctor', label: t('doctor') },
          { value: 'reception', label: t('reception') },
        ]}
      />

      {/* Notifications */}
      <SectionHeader title={t('notifications')} />
      <Card padded={false}>
        <ToggleRow
          icon="sunny-outline"
          label={t('morningPush')}
          value={morningPush}
          onValueChange={setMorningPush}
        />
        <Divider />
        <ToggleRow
          icon="notifications-outline"
          label={t('appointmentReminders')}
          value={reminders}
          onValueChange={setReminders}
          last
        />
      </Card>

      {/* Clinic profile */}
      <SectionHeader title={t('clinicProfile')} />
      <Card padded={false}>
        <InfoRow icon="business-outline" label={bi(clinic.name)} value={bi(clinic.specialty)} />
        <Divider />
        <InfoRow icon="location-outline" label={bi(clinic.address)} />
        <Divider />
        <InfoRow icon="call-outline" label={clinic.phone} last />
      </Card>

      <Txt variant="caption" color={colors.slate300} center style={{ marginTop: space.xl }}>
        {t('appName')} · v1
      </Txt>
    </Screen>
  );

  function Divider() {
    return <View style={{ height: 1, backgroundColor: colors.border, marginHorizontal: space.lg }} />;
  }

  function RowShell({ icon, children, last }: { icon: keyof typeof Ionicons.glyphMap; children: React.ReactNode; last?: boolean }) {
    return (
      <View
        style={{
          flexDirection: rowDir,
          alignItems: 'center',
          gap: space.md,
          paddingHorizontal: space.lg,
          paddingVertical: space.lg,
        }}>
        <View
          style={{
            width: 38,
            height: 38,
            borderRadius: radius.md,
            backgroundColor: colors.blueTint,
            alignItems: 'center',
            justifyContent: 'center',
          }}>
          <Ionicons name={icon} size={18} color={colors.blue} />
        </View>
        {children}
      </View>
    );
  }

  function ToggleRow({
    icon,
    label,
    value,
    onValueChange,
    last,
  }: {
    icon: keyof typeof Ionicons.glyphMap;
    label: string;
    value: boolean;
    onValueChange: (v: boolean) => void;
    last?: boolean;
  }) {
    return (
      <RowShell icon={icon} last={last}>
        <Txt variant="body" style={{ flex: 1 }}>
          {label}
        </Txt>
        <Switch
          value={value}
          onValueChange={onValueChange}
          trackColor={{ false: colors.slate300, true: colors.blue }}
          thumbColor="#fff"
        />
      </RowShell>
    );
  }

  function InfoRow({
    icon,
    label,
    value,
    last,
  }: {
    icon: keyof typeof Ionicons.glyphMap;
    label: string;
    value?: string;
    last?: boolean;
  }) {
    return (
      <RowShell icon={icon} last={last}>
        <View style={{ flex: 1 }}>
          <Txt variant="body" weight="medium">
            {label}
          </Txt>
          {value && (
            <Txt variant="caption" color={colors.slate500} style={{ marginTop: 2 }}>
              {value}
            </Txt>
          )}
        </View>
      </RowShell>
    );
  }
}
