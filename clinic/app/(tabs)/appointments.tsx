import React, { useMemo, useState } from 'react';
import { Pressable, ScrollView, View } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { useRouter } from 'expo-router';

import { colors, radius, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { Appointment, appointments, getPatient } from '@/constants/data';
import {
  Avatar,
  Button,
  EmptyState,
  Pill,
  Screen,
  Segmented,
  TopBar,
  Txt,
  useToast,
} from '@/components/ui';
import { PillTone } from '@/components/ui';

type Period = 'all' | 'morning' | 'afternoon' | 'evening';

// A demo week. The middle day is "today".
const week = [
  { d: 'Sun', n: '23', ar: 'أحد' },
  { d: 'Mon', n: '24', ar: 'اثنين' },
  { d: 'Tue', n: '25', ar: 'ثلاثاء', today: true },
  { d: 'Wed', n: '26', ar: 'أربعاء' },
  { d: 'Thu', n: '27', ar: 'خميس' },
  { d: 'Fri', n: '28', ar: 'جمعة' },
];

export default function AppointmentsScreen() {
  const { role, t, bi, isRTL, rowDir, lang } = useApp();
  const router = useRouter();
  const toast = useToast();
  const [period, setPeriod] = useState<Period>('all');
  const [day, setDay] = useState(2);

  const isReception = role === 'reception';

  const filtered = useMemo(
    () => (period === 'all' ? appointments : appointments.filter((a) => a.period === period)),
    [period]
  );

  return (
    <Screen
      header={
        <TopBar
          title={isReception ? t('liveQueue') : t('mySchedule')}
          eyebrow={t('todaysList')}
          right={isReception ? undefined : <Pill label={`${appointments.length}`} tone="chronic" />}
        />
      }>
      {/* Reception leads with the one primary action */}
      {isReception && (
        <Button label={t('book')} icon="add" fullWidth onPress={() => router.push('/book')} style={{ marginTop: space.sm }} />
      )}

      {/* Day selector */}
      <ScrollView
        horizontal
        showsHorizontalScrollIndicator={false}
        contentContainerStyle={{ gap: space.sm, flexDirection: isRTL ? 'row-reverse' : 'row', paddingVertical: space.lg }}>
        {week.map((w, i) => {
          const active = i === day;
          return (
            <Pressable
              key={w.n}
              onPress={() => setDay(i)}
              style={{
                width: 56,
                paddingVertical: space.md,
                borderRadius: radius.md,
                alignItems: 'center',
                gap: 4,
                backgroundColor: active ? colors.blue : colors.surface,
                borderWidth: 1,
                borderColor: active ? colors.blue : colors.border,
              }}>
              <Txt variant="caption" color={active ? 'rgba(255,255,255,0.8)' : colors.slate500}>
                {lang === 'ar' ? w.ar : w.d}
              </Txt>
              <Txt variant="h3" tabular color={active ? '#fff' : colors.ink}>
                {w.n}
              </Txt>
            </Pressable>
          );
        })}
      </ScrollView>

      {/* Period filter */}
      <Segmented
        scroll
        value={period}
        onChange={setPeriod}
        options={[
          { value: 'all', label: t('all') },
          { value: 'morning', label: t('morning') },
          { value: 'afternoon', label: t('afternoon') },
          { value: 'evening', label: t('evening') },
        ]}
      />

      {/* Queue */}
      <View style={{ marginTop: space.lg, gap: space.sm }}>
        {filtered.length === 0 ? (
          <EmptyState icon="calendar-outline" message={t('noResults')} />
        ) : (
          filtered.map((a) => (
            <AppointmentCard
              key={a.id}
              appt={a}
              onPress={() => router.push(`/patient/${a.patientId}`)}
              onReschedule={isReception ? () => toast(t('bookingConfirmed', { time: a.time }), 'info') : undefined}
            />
          ))
        )}
      </View>
    </Screen>
  );

  function AppointmentCard({
    appt,
    onPress,
    onReschedule,
  }: {
    appt: Appointment;
    onPress: () => void;
    onReschedule?: () => void;
  }) {
    const p = getPatient(appt.patientId)!;
    const active = appt.status === 'waiting';
    const tone: PillTone = active ? 'chronic' : 'neutral';
    const statusLabel = active ? t('waiting') : t('upcoming');

    return (
      <View
        style={{
          backgroundColor: colors.surface,
          borderRadius: radius.lg,
          borderWidth: 1,
          borderColor: active ? colors.blue : colors.border,
          padding: space.lg,
        }}>
        <Pressable onPress={onPress} style={{ flexDirection: rowDir, alignItems: 'center', gap: space.md }}>
          <Avatar name={bi(p.name)} />
          <View style={{ flex: 1 }}>
            <View style={{ flexDirection: rowDir, alignItems: 'center', justifyContent: 'space-between' }}>
              <Txt variant="h3">{bi(p.name)}</Txt>
              <Txt variant="caption" weight="semibold" tabular color={colors.blue}>
                {appt.time}
              </Txt>
            </View>
            <View style={{ flexDirection: rowDir, alignItems: 'center', gap: space.sm, marginTop: 6 }}>
              <Ionicons name="medical-outline" size={14} color={colors.slate500} />
              <Txt variant="caption" color={colors.slate500} style={{ flex: 1 }}>
                {bi(appt.reason)}
              </Txt>
              <Pill label={statusLabel} tone={tone} />
            </View>
          </View>
        </Pressable>

        {onReschedule && (
          <View style={{ flexDirection: rowDir, gap: space.sm, marginTop: space.md }}>
            <Button label={t('reschedule')} variant="secondary" icon="time-outline" onPress={onReschedule} style={{ flex: 1 }} />
            <Button label={t('call')} variant="ghost" icon="call-outline" onPress={() => {}} style={{ flex: 1 }} />
          </View>
        )}
      </View>
    );
  }
}
