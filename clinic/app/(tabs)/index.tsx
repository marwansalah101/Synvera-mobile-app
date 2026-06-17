import React from 'react';
import { View } from 'react-native';
import { LinearGradient } from 'expo-linear-gradient';
import { Ionicons } from '@expo/vector-icons';
import { Redirect, useRouter } from 'expo-router';

import { colors, radius, shadow, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import {
  appointments,
  getPatient,
  monthlyTrend,
  patients,
  todayKpis,
  users,
} from '@/constants/data';
import { formatMoney } from '@/utils/format';
import {
  Card,
  IconButton,
  KpiCard,
  QueueRow,
  Screen,
  SectionHeader,
  TopBar,
  Txt,
  useToast,
} from '@/components/ui';
import { PatientCard } from '@/components/PatientCard';
import { RevenueChart } from '@/components/RevenueChart';

export default function DashboardScreen() {
  const { role, t, bi, font, rowDir } = useApp();
  const router = useRouter();
  const toast = useToast();

  // Reception has no dashboard — send them to the live queue.
  if (role === 'reception') return <Redirect href="/appointments" />;

  const me = users[role];
  const nextAppt = appointments.find((a) => a.status === 'waiting');
  const nextPatient = nextAppt ? getPatient(nextAppt.patientId) : undefined;
  const isManager = role === 'manager';

  return (
    <Screen
      header={
        <TopBar
          eyebrow={`${t('goodMorning')} · ${bi(me.name)}`}
          title={t('todayAtClinic')}
          right={<IconButton name="notifications-outline" />}
        />
      }>
      {/* Live revenue hero — the manager's "from anywhere" number */}
      {isManager && (
        <LinearGradient
          colors={['#16407A', colors.navy]}
          start={{ x: 1, y: 0 }}
          end={{ x: 0, y: 1 }}
          style={{ borderRadius: radius.xl, padding: space.xl, marginTop: space.sm, ...shadow.e2 }}>
          <View style={{ flexDirection: rowDir, alignItems: 'center', justifyContent: 'space-between' }}>
            <Txt variant="micro" color={colors.onNavyMuted}>
              {t('revenueToday')}
            </Txt>
            <View style={{ flexDirection: rowDir, alignItems: 'center', gap: 6 }}>
              <View style={{ width: 7, height: 7, borderRadius: 4, backgroundColor: colors.success }} />
              <Txt variant="caption" color={colors.onNavyMuted}>
                {t('liveRevenue')}
              </Txt>
            </View>
          </View>
          <View style={{ flexDirection: rowDir, alignItems: 'baseline', gap: 6, marginTop: space.sm }}>
            <Txt variant="display" tabular color={colors.gold}>
              {formatMoney(todayKpis.revenue)}
            </Txt>
            <Txt variant="h3" color={colors.gold}>
              {t('egp')}
            </Txt>
          </View>
        </LinearGradient>
      )}

      {/* Doctor's next patient — the signature card */}
      {!isManager && nextPatient && (
        <View style={{ marginTop: space.sm }}>
          <SectionHeader title={t('upNext')} actionLabel={t('viewAll')} onAction={() => router.push('/appointments')} />
          <PatientCard
            patient={nextPatient}
            onSendPrescription={() => toast(t('prescriptionSent', { name: bi(nextPatient.name) }))}
            onOpenHistory={() => router.push(`/patient/${nextPatient.id}`)}
          />
        </View>
      )}

      {/* KPI grid */}
      <View style={{ flexDirection: 'row', gap: space.md, marginTop: isManager ? space.xl : space.lg }}>
        <KpiCard
          label={t('revenueToday')}
          value={formatMoney(todayKpis.revenue)}
          unit={t('egp')}
          icon="trending-up"
          tone="gold"
        />
        <KpiCard label={t('patientsToday')} value={String(todayKpis.patients)} icon="people-outline" />
      </View>
      <View style={{ flexDirection: 'row', gap: space.md, marginTop: space.md }}>
        <KpiCard label={t('waitingNow')} value={String(todayKpis.waiting)} icon="time-outline" tone="blue" />
        <KpiCard
          label={t('unpaid')}
          value={String(todayKpis.unpaid)}
          unit={`· ${formatMoney(todayKpis.unpaidValue)} ${t('egp')}`}
          icon="alert-circle-outline"
          tone="warning"
        />
      </View>

      {/* Manager: monthly trend + month total */}
      {isManager && (
        <>
          <SectionHeader title={t('monthlyPerformance')} />
          <Card>
            <RevenueChart data={monthlyTrend} />
          </Card>
          <View style={{ marginTop: space.md }}>
            <Card>
              <View style={{ flexDirection: rowDir, alignItems: 'center', justifyContent: 'space-between' }}>
                <View style={{ flexDirection: rowDir, alignItems: 'center', gap: space.md }}>
                  <View
                    style={{
                      width: 40,
                      height: 40,
                      borderRadius: radius.md,
                      backgroundColor: colors.blueTint,
                      alignItems: 'center',
                      justifyContent: 'center',
                    }}>
                    <Ionicons name="people" size={20} color={colors.blue} />
                  </View>
                  <Txt variant="body" color={colors.slate700}>
                    {t('totalPatientsSeen')}
                  </Txt>
                </View>
                <Txt variant="h2" tabular>
                  342
                </Txt>
              </View>
            </Card>
          </View>
        </>
      )}

      {/* Doctor: today's list preview */}
      {!isManager && (
        <>
          <SectionHeader title={t('todaysList')} actionLabel={t('viewAll')} onAction={() => router.push('/appointments')} />
          {appointments.slice(0, 3).map((a) => {
            const p = getPatient(a.patientId)!;
            return (
              <QueueRow
                key={a.id}
                time={a.time}
                name={bi(p.name)}
                reason={bi(a.reason)}
                active={a.status === 'waiting' && a.id === nextAppt?.id}
                statusLabel={t('waiting')}
                onPress={() => router.push(`/patient/${p.id}`)}
              />
            );
          })}
        </>
      )}

      {/* tiny credit so the role is obvious in the demo */}
      <Txt variant="caption" color={colors.slate300} center style={{ fontFamily: font('regular'), marginTop: space.xl }}>
        {bi(users[role].role)} · {patients.length} {t('visitsLabel')}
      </Txt>
    </Screen>
  );
}
