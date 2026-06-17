import React, { useState } from 'react';
import { Pressable, View } from 'react-native';
import { useRouter } from 'expo-router';

import { colors, radius, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { Button, IconButton, Input, Screen, TopBar, Txt, useToast } from '@/components/ui';

const SLOTS = ['9:00', '9:30', '10:00', '10:30', '11:00', '11:30', '4:00', '4:30', '5:00', '5:30'];

export default function BookScreen() {
  const { t, rowDir } = useApp();
  const router = useRouter();
  const toast = useToast();

  const [phone, setPhone] = useState('');
  const [reason, setReason] = useState('');
  const [time, setTime] = useState<string | null>(null);

  const confirm = () => {
    if (!time) return;
    toast(t('bookingConfirmed', { time }));
    router.back();
  };

  return (
    <Screen
      header={
        <TopBar title={t('bookAppointment')} right={<IconButton name="close" onPress={() => router.back()} />} />
      }>
      <View style={{ gap: space.lg, marginTop: space.sm }}>
        <Input label={t('patientPhone')} value={phone} onChangeText={setPhone} placeholder={t('phonePlaceholder')} keyboardType="phone-pad" />
        <Input label={t('reasonForVisit')} value={reason} onChangeText={setReason} placeholder={t('reasonPlaceholder')} />

        <View>
          <Txt variant="caption" weight="medium" color={colors.slate700} style={{ marginBottom: space.md }}>
            {t('pickTime')}
          </Txt>
          <View style={{ flexDirection: rowDir, flexWrap: 'wrap', gap: space.sm }}>
            {SLOTS.map((s) => {
              const active = s === time;
              return (
                <Pressable
                  key={s}
                  onPress={() => setTime(s)}
                  style={({ pressed }) => [
                    {
                      width: '31%',
                      paddingVertical: space.md,
                      borderRadius: radius.md,
                      alignItems: 'center',
                      backgroundColor: active ? colors.blue : colors.surface,
                      borderWidth: 1,
                      borderColor: active ? colors.blue : colors.border,
                    },
                    pressed && { opacity: 0.85 },
                  ]}>
                  <Txt variant="body" weight="semibold" tabular color={active ? '#fff' : colors.ink}>
                    {s}
                  </Txt>
                </Pressable>
              );
            })}
          </View>
        </View>
      </View>

      <View style={{ marginTop: space.xxl }}>
        <Button label={t('confirmBooking')} icon="checkmark" fullWidth disabled={!time} onPress={confirm} size="lg" />
      </View>
    </Screen>
  );
}
