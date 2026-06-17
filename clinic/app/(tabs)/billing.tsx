import React, { useMemo, useState } from 'react';
import { View } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { LinearGradient } from 'expo-linear-gradient';

import { colors, radius, shadow, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { getPatient, PaymentMethod, visits as seedVisits } from '@/constants/data';
import { formatMoney } from '@/utils/format';
import { Button, Card, Input, Screen, SectionHeader, TopBar, Txt, useToast } from '@/components/ui';

export default function BillingScreen() {
  const { t, bi, rowDir } = useApp();
  const toast = useToast();

  const [rows, setRows] = useState(seedVisits.map((v) => ({ ...v })));
  const [fee, setFee] = useState('350');

  const { collected, outstanding } = useMemo(() => {
    let c = 0;
    let o = 0;
    for (const v of rows) (v.status === 'paid' ? (c += v.fee) : (o += v.fee));
    return { collected: c, outstanding: o };
  }, [rows]);

  const logFee = (method: PaymentMethod) => {
    const amount = Number(fee) || 0;
    const methodLabel = method === 'cash' ? t('cash') : method === 'card' ? t('card') : t('markUnpaid');
    toast(t('feeLogged', { amount: formatMoney(amount), method: methodLabel }));
  };

  const collect = (id: string) => {
    setRows((prev) => prev.map((v) => (v.id === id ? { ...v, status: 'paid', method: 'cash' } : v)));
    const v = rows.find((r) => r.id === id);
    if (v) toast(t('collectedToast', { amount: formatMoney(v.fee) }));
  };

  return (
    <Screen header={<TopBar title={t('tabBilling')} eyebrow={t('daySummary')} />}>
      {/* End-of-day summary */}
      <LinearGradient
        colors={['#16407A', colors.navy]}
        start={{ x: 1, y: 0 }}
        end={{ x: 0, y: 1 }}
        style={{ borderRadius: radius.xl, padding: space.xl, marginTop: space.sm, ...shadow.e2 }}>
        <View style={{ flexDirection: rowDir, justifyContent: 'space-between' }}>
          <View style={{ flex: 1 }}>
            <Txt variant="micro" color={colors.onNavyMuted}>
              {t('collected')}
            </Txt>
            <View style={{ flexDirection: rowDir, alignItems: 'baseline', gap: 5, marginTop: space.sm }}>
              <Txt variant="h1" tabular color={colors.gold}>
                {formatMoney(collected)}
              </Txt>
              <Txt variant="caption" weight="semibold" color={colors.gold}>
                {t('egp')}
              </Txt>
            </View>
          </View>
          <View style={{ width: 1, backgroundColor: 'rgba(255,255,255,0.12)', marginHorizontal: space.lg }} />
          <View style={{ flex: 1 }}>
            <Txt variant="micro" color={colors.onNavyMuted}>
              {t('outstanding')}
            </Txt>
            <View style={{ flexDirection: rowDir, alignItems: 'baseline', gap: 5, marginTop: space.sm }}>
              <Txt variant="h1" tabular color="#fff">
                {formatMoney(outstanding)}
              </Txt>
              <Txt variant="caption" weight="semibold" color={colors.onNavyMuted}>
                {t('egp')}
              </Txt>
            </View>
          </View>
        </View>
      </LinearGradient>

      {/* Log a visit fee */}
      <SectionHeader title={t('logVisitFee')} />
      <Card>
        <Input label={t('feeAmount')} value={fee} onChangeText={setFee} keyboardType="number-pad" />
        <Txt variant="caption" color={colors.slate500} style={{ marginTop: space.md, marginBottom: space.sm }}>
          {t('howPaid')}
        </Txt>
        <View style={{ flexDirection: rowDir, gap: space.sm }}>
          <Button label={t('cash')} icon="cash-outline" variant="secondary" onPress={() => logFee('cash')} style={{ flex: 1 }} />
          <Button label={t('card')} icon="card-outline" variant="secondary" onPress={() => logFee('card')} style={{ flex: 1 }} />
          <Button label={t('markUnpaid')} variant="secondary" onPress={() => logFee('unpaid')} style={{ flex: 1 }} />
        </View>
      </Card>

      {/* Today's visits */}
      <SectionHeader title={t('todaysVisits')} />
      <View style={{ gap: space.sm }}>
        {rows.map((v) => {
          const p = getPatient(v.patientId)!;
          const unpaid = v.status === 'unpaid';
          return (
            <Card key={v.id}>
              <View style={{ flexDirection: rowDir, alignItems: 'center', justifyContent: 'space-between' }}>
                <View style={{ flex: 1 }}>
                  <Txt variant="body" weight="semibold">
                    {bi(p.name)}
                  </Txt>
                  <View style={{ flexDirection: rowDir, alignItems: 'center', gap: space.sm, marginTop: 2 }}>
                    <Txt variant="caption" color={colors.slate500}>
                      {bi(v.date)}
                    </Txt>
                    {!unpaid && (
                      <View style={{ flexDirection: rowDir, alignItems: 'center', gap: 4 }}>
                        <Ionicons
                          name={v.method === 'card' ? 'card-outline' : 'cash-outline'}
                          size={13}
                          color={colors.slate500}
                        />
                        <Txt variant="caption" color={colors.slate500}>
                          {v.method === 'card' ? t('card') : t('cash')}
                        </Txt>
                      </View>
                    )}
                  </View>
                </View>
                <View style={{ alignItems: 'flex-end', gap: 4 }}>
                  <Txt variant="h3" tabular color={unpaid ? colors.warning : colors.ink}>
                    {formatMoney(v.fee)}
                  </Txt>
                  <Txt variant="caption" weight="semibold" color={unpaid ? colors.warning : colors.success}>
                    {unpaid ? t('unpaid') : t('paid')}
                  </Txt>
                </View>
              </View>

              <View style={{ flexDirection: rowDir, gap: space.sm, marginTop: space.md }}>
                {unpaid ? (
                  <Button label={`${t('collect')} ${formatMoney(v.fee)}`} variant="gold" icon="wallet-outline" onPress={() => collect(v.id)} style={{ flex: 1 }} />
                ) : (
                  <Button
                    label={t('sendReceipt')}
                    variant="secondary"
                    icon="receipt-outline"
                    onPress={() => toast(t('receiptSent', { name: bi(p.name) }))}
                    style={{ flex: 1 }}
                  />
                )}
              </View>
            </Card>
          );
        })}
      </View>
    </Screen>
  );
}
