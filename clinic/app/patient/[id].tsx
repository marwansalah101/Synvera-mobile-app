import React from 'react';
import { View } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { useLocalSearchParams, useRouter } from 'expo-router';

import { colors, radius, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { getHistory, getPatient } from '@/constants/data';
import { formatMoney } from '@/utils/format';
import { Card, EmptyState, IconButton, Pill, Screen, SectionHeader, TopBar, Txt, useToast } from '@/components/ui';
import { PatientCard } from '@/components/PatientCard';

export default function PatientFileScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const { t, bi, rowDir } = useApp();
  const router = useRouter();
  const toast = useToast();

  const patient = getPatient(String(id));
  if (!patient) {
    return (
      <Screen header={<TopBar title={t('patientFile')} onBack={() => router.back()} />}>
        <EmptyState icon="alert-circle-outline" message={t('noResults')} />
      </Screen>
    );
  }

  const visits = getHistory(patient.id);

  return (
    <Screen
      header={
        <TopBar
          title={t('patientFile')}
          onBack={() => router.back()}
          right={<IconButton name="call-outline" tone="primary" />}
        />
      }>
      <View style={{ marginTop: space.sm }}>
        <PatientCard
          patient={patient}
          onSendPrescription={() => toast(t('prescriptionSent', { name: bi(patient.name) }))}
          onOpenHistory={() => {}}
        />
      </View>

      {/* Reassure when there's no allergy — stated plainly, never buried */}
      {!patient.allergy && (
        <View style={{ flexDirection: rowDir, alignItems: 'center', gap: space.sm, marginTop: space.md }}>
          <Ionicons name="shield-checkmark-outline" size={16} color={colors.success} />
          <Txt variant="caption" color={colors.slate500}>
            {t('noKnownAllergies')}
          </Txt>
        </View>
      )}

      {/* Quick stats */}
      <View style={{ flexDirection: 'row', gap: space.md, marginTop: space.lg }}>
        <Stat label={t('visitsLabel')} value={String(patient.visits)} />
        <Stat label={t('lastVisit')} value={bi(patient.lastVisit)} />
        <Stat label={t('fileNo')} value={patient.fileNo} />
      </View>

      {/* Visit history */}
      <SectionHeader title={t('history')} />
      {visits.length === 0 ? (
        <Card>
          <Txt variant="body" color={colors.slate500} center>
            {t('noResults')}
          </Txt>
        </Card>
      ) : (
        <View style={{ gap: space.sm }}>
          {visits.map((v, i) => (
            <Card key={i}>
              <View style={{ flexDirection: rowDir, alignItems: 'center', justifyContent: 'space-between' }}>
                <View style={{ flex: 1 }}>
                  <Txt variant="body" weight="semibold">
                    {bi(v.reason)}
                  </Txt>
                  <Txt variant="caption" color={colors.slate500} style={{ marginTop: 2 }}>
                    {bi(v.date)}
                  </Txt>
                </View>
                <View style={{ alignItems: 'flex-end', gap: 6 }}>
                  <Txt variant="body" weight="semibold" tabular>
                    {formatMoney(v.fee)} {t('egp')}
                  </Txt>
                  <Pill
                    label={v.status === 'paid' ? t('paid') : t('unpaid')}
                    tone={v.status === 'paid' ? 'paid' : 'unpaid'}
                  />
                </View>
              </View>
            </Card>
          ))}
        </View>
      )}
    </Screen>
  );

  function Stat({ label, value }: { label: string; value: string }) {
    return (
      <View
        style={{
          flex: 1,
          backgroundColor: colors.surface,
          borderRadius: radius.md,
          borderWidth: 1,
          borderColor: colors.border,
          padding: space.md,
          alignItems: 'center',
          gap: 4,
        }}>
        <Txt variant="h3" tabular center>
          {value}
        </Txt>
        <Txt variant="caption" color={colors.slate500} center numberOfLines={1}>
          {label}
        </Txt>
      </View>
    );
  }
}
