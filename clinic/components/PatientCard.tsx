import React from 'react';
import { View } from 'react-native';
import { LinearGradient } from 'expo-linear-gradient';
import { Ionicons } from '@expo/vector-icons';
import { colors, radius, shadow, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { Patient } from '@/constants/data';
import { Button } from './ui/Button';
import { Txt } from './ui/Txt';

/**
 * The signature element. A deep navy surface that separates the patient in
 * front of the doctor from everything else, with the red allergy strip as the
 * single loudest thing in the product. This is the one place Medaar raises its
 * voice — everywhere else stays quiet.
 */
export function PatientCard({
  patient,
  onSendPrescription,
  onOpenHistory,
}: {
  patient: Patient;
  onSendPrescription?: () => void;
  onOpenHistory?: () => void;
}) {
  const { t, bi, rowDir, textStart } = useApp();

  return (
    <View style={{ borderRadius: radius.xl, overflow: 'hidden', ...shadow.e3 }}>
      {/* Allergy strip — sacred red, never softened, never buried */}
      {patient.allergy && (
        <View
          style={{
            flexDirection: rowDir,
            alignItems: 'center',
            gap: space.sm,
            backgroundColor: colors.danger,
            paddingVertical: 10,
            paddingHorizontal: space.xl,
          }}>
          <View
            style={{
              width: 7,
              height: 7,
              borderRadius: 4,
              backgroundColor: '#fff',
              shadowColor: '#fff',
              shadowOpacity: 0.5,
              shadowRadius: 3,
            }}
          />
          <Txt variant="caption" weight="semibold" color="#fff">
            {t('allergy')} — {bi(patient.allergy)}
          </Txt>
        </View>
      )}

      <LinearGradient
        colors={['#16407A', colors.navy]}
        start={{ x: 1, y: 0 }}
        end={{ x: 0, y: 1 }}
        style={{ padding: space.xl }}>
        {/* Top: name + meta vs file number */}
        <View style={{ flexDirection: rowDir, justifyContent: 'space-between', alignItems: 'flex-start' }}>
          <View style={{ flex: 1 }}>
            <Txt variant="h2" color="#fff">
              {bi(patient.name)}
            </Txt>
            <Txt variant="caption" color={colors.onNavyMuted} style={{ marginTop: 4 }}>
              {patient.age} {t('years')} · {bi(patient.gender)} · {t('lastVisit')} {bi(patient.lastVisit)}
            </Txt>
          </View>
          <View>
            <Txt variant="caption" tabular color={colors.onNavyFaint} align={textStart}>
              #{patient.fileNo}
            </Txt>
            <Txt variant="caption" tabular color={colors.onNavyFaint} align={textStart} style={{ marginTop: 2 }}>
              {patient.phone}
            </Txt>
          </View>
        </View>

        {/* Tags: chronic conditions + visit count */}
        <View style={{ flexDirection: rowDir, flexWrap: 'wrap', gap: space.sm, marginTop: space.lg }}>
          {patient.chronic.map((c, i) => (
            <Tag key={i} label={`${t('chronic')}: ${bi(c)}`} />
          ))}
          <Tag label={`${patient.visits} ${t('visitsLabel')}`} />
        </View>

        {/* Actions: one primary, one line */}
        <View style={{ flexDirection: rowDir, gap: space.sm, marginTop: space.xl }}>
          <Button
            label={t('sendPrescription')}
            icon="paper-plane-outline"
            variant="primary"
            onPress={onSendPrescription}
            style={{ flex: 1 }}
          />
          <Button label={t('openHistory')} variant="line" onPress={onOpenHistory} style={{ flex: 1 }} />
        </View>
      </LinearGradient>
    </View>
  );
}

function Tag({ label }: { label: string }) {
  return (
    <View
      style={{
        backgroundColor: 'rgba(255,255,255,0.10)',
        borderRadius: radius.pill,
        paddingVertical: 5,
        paddingHorizontal: 11,
      }}>
      <Txt variant="caption" weight="semibold" color="#DCE7F7">
        {label}
      </Txt>
    </View>
  );
}
