import React, { useMemo, useState } from 'react';
import { Pressable, View } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { useRouter } from 'expo-router';

import { colors, radius, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { Patient, patients } from '@/constants/data';
import {
  Avatar,
  EmptyState,
  IconButton,
  Pill,
  Screen,
  SearchBar,
  Segmented,
  TopBar,
  Txt,
} from '@/components/ui';

type Filter = 'all' | 'new' | 'chronic';

export default function PatientsScreen() {
  const { t, bi, rowDir, isRTL } = useApp();
  const router = useRouter();
  const [q, setQ] = useState('');
  const [filter, setFilter] = useState<Filter>('all');

  const results = useMemo(() => {
    const term = q.trim().toLowerCase();
    return patients.filter((p) => {
      const matchesTerm =
        !term ||
        p.name.en.toLowerCase().includes(term) ||
        p.name.ar.includes(term) ||
        p.phone.includes(term);
      const matchesFilter =
        filter === 'all' || (filter === 'new' && p.isNew) || (filter === 'chronic' && p.chronic.length > 0);
      return matchesTerm && matchesFilter;
    });
  }, [q, filter]);

  return (
    <Screen
      header={
        <TopBar
          title={t('tabPatients')}
          eyebrow={`${patients.length} ${t('allPatients')}`}
          right={<IconButton name="person-add-outline" tone="primary" />}
        />
      }>
      <View style={{ marginTop: space.sm }}>
        <SearchBar value={q} onChangeText={setQ} placeholder={t('searchPatients')} />
      </View>

      <View style={{ marginTop: space.lg }}>
        <Segmented
          value={filter}
          onChange={setFilter}
          options={[
            { value: 'all', label: t('all') },
            { value: 'new', label: t('newPatient') },
            { value: 'chronic', label: t('chronic') },
          ]}
        />
      </View>

      <View style={{ marginTop: space.lg, gap: space.sm }}>
        {results.length === 0 ? (
          <EmptyState icon="people-outline" message={q ? t('noResults') : t('noPatients')} />
        ) : (
          results.map((p) => <PatientRow key={p.id} p={p} />)
        )}
      </View>
    </Screen>
  );

  function PatientRow({ p }: { p: Patient }) {
    return (
      <Pressable
        onPress={() => router.push(`/patient/${p.id}`)}
        style={({ pressed }) => [
          {
            flexDirection: rowDir,
            alignItems: 'center',
            gap: space.md,
            backgroundColor: colors.surface,
            borderRadius: radius.lg,
            borderWidth: 1,
            borderColor: colors.border,
            padding: space.md,
          },
          pressed && { opacity: 0.85 },
        ]}>
        <Avatar name={bi(p.name)} />
        <View style={{ flex: 1 }}>
          <View style={{ flexDirection: rowDir, alignItems: 'center', gap: space.sm }}>
            <Txt variant="h3">{bi(p.name)}</Txt>
            {p.allergy && <Pill label={t('allergy')} tone="danger" />}
            {p.isNew && <Pill label={t('newPatient')} tone="new" />}
          </View>
          <Txt variant="caption" color={colors.slate500} style={{ marginTop: 2 }}>
            {p.age} {t('years')} · {bi(p.gender)} · {t('lastVisit')} {bi(p.lastVisit)}
          </Txt>
          {p.chronic.length > 0 && (
            <View style={{ flexDirection: rowDir, gap: space.xs, marginTop: space.sm, flexWrap: 'wrap' }}>
              {p.chronic.map((c, i) => (
                <Pill key={i} label={bi(c)} tone="chronic" />
              ))}
            </View>
          )}
        </View>
        <Ionicons name={isRTL ? 'chevron-back' : 'chevron-forward'} size={18} color={colors.slate300} />
      </Pressable>
    );
  }
}
