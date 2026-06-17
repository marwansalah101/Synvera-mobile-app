import { View, Text, StyleSheet, ScrollView } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { Ionicons } from '@expo/vector-icons';
import { colors, spacing, fontSize, radius } from '../../theme';

const SUMMARY = [
  { label: 'Total Collected', value: '$0.00', icon: 'checkmark-circle-outline', color: colors.success },
  { label: 'Pending', value: '$0.00', icon: 'time-outline', color: colors.accent500 },
  { label: 'Overdue', value: '$0.00', icon: 'alert-circle-outline', color: colors.error },
];

export default function BillingScreen() {
  const insets = useSafeAreaInsets();

  return (
    <View style={[styles.screen, { paddingTop: insets.top }]}>
      <View style={styles.header}>
        <Text style={styles.title}>Billing</Text>
      </View>

      <ScrollView contentContainerStyle={styles.body} showsVerticalScrollIndicator={false}>
        {SUMMARY.map((item) => (
          <View key={item.label} style={styles.summaryRow}>
            <Ionicons name={item.icon} size={22} color={item.color} />
            <Text style={styles.summaryLabel}>{item.label}</Text>
            <Text style={[styles.summaryValue, { color: item.color }]}>{item.value}</Text>
          </View>
        ))}

        <View style={styles.emptyCard}>
          <Ionicons name="receipt-outline" size={48} color={colors.border} />
          <Text style={styles.emptyTitle}>No invoices yet</Text>
          <Text style={styles.emptyText}>Generated invoices will appear here</Text>
        </View>
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: {
    flex: 1,
    backgroundColor: colors.screenBg,
  },
  header: {
    backgroundColor: colors.primary800,
    paddingHorizontal: spacing.base,
    paddingBottom: spacing.lg,
    paddingTop: spacing.sm,
  },
  title: {
    fontSize: fontSize['2xl'],
    color: colors.white,
    fontWeight: '700',
  },
  body: {
    padding: spacing.base,
    gap: spacing.sm,
  },
  summaryRow: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: colors.cardBg,
    borderRadius: radius.md,
    padding: spacing.base,
    gap: spacing.sm,
    borderWidth: 1,
    borderColor: colors.border,
  },
  summaryLabel: {
    flex: 1,
    fontSize: fontSize.base,
    color: colors.text,
    fontWeight: '500',
  },
  summaryValue: {
    fontSize: fontSize.base,
    fontWeight: '700',
  },
  emptyCard: {
    marginTop: spacing.xl,
    alignItems: 'center',
    gap: spacing.sm,
    paddingVertical: spacing['3xl'],
  },
  emptyTitle: {
    fontSize: fontSize.lg,
    fontWeight: '600',
    color: colors.text,
  },
  emptyText: {
    fontSize: fontSize.sm,
    color: colors.textMuted,
  },
});
