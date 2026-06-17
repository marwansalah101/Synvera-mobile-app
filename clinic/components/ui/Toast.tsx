import React, { createContext, useCallback, useContext, useEffect, useRef, useState } from 'react';
import { Animated, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { Ionicons } from '@expo/vector-icons';
import { colors, radius, shadow, space } from '@/constants/theme';
import { useApp } from '@/context/AppContext';
import { Txt } from './Txt';

type Tone = 'success' | 'info';
type ToastFn = (message: string, tone?: Tone) => void;

const ToastContext = createContext<ToastFn>(() => {});

export function ToastProvider({ children }: { children: React.ReactNode }) {
  const insets = useSafeAreaInsets();
  const { rowDir } = useApp();
  const [msg, setMsg] = useState<string | null>(null);
  const [tone, setTone] = useState<Tone>('success');
  const opacity = useRef(new Animated.Value(0)).current;
  const translateY = useRef(new Animated.Value(20)).current;
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);

  const show = useCallback<ToastFn>(
    (message, t = 'success') => {
      setMsg(message);
      setTone(t);
      if (timer.current) clearTimeout(timer.current);
      Animated.parallel([
        Animated.timing(opacity, { toValue: 1, duration: 180, useNativeDriver: true }),
        Animated.spring(translateY, { toValue: 0, useNativeDriver: true, friction: 8 }),
      ]).start();
      timer.current = setTimeout(() => {
        Animated.parallel([
          Animated.timing(opacity, { toValue: 0, duration: 220, useNativeDriver: true }),
          Animated.timing(translateY, { toValue: 20, duration: 220, useNativeDriver: true }),
        ]).start(() => setMsg(null));
      }, 2800);
    },
    [opacity, translateY]
  );

  useEffect(() => () => { if (timer.current) clearTimeout(timer.current); }, []);

  return (
    <ToastContext.Provider value={show}>
      {children}
      {msg && (
        <Animated.View
          pointerEvents="none"
          style={{
            position: 'absolute',
            left: space.lg,
            right: space.lg,
            bottom: insets.bottom + 84,
            opacity,
            transform: [{ translateY }],
          }}>
          <View
            style={{
              flexDirection: rowDir,
              alignItems: 'center',
              gap: space.sm,
              backgroundColor: colors.navy,
              borderRadius: radius.md,
              paddingVertical: space.md,
              paddingHorizontal: space.lg,
              ...shadow.e3,
            }}>
            <Ionicons
              name={tone === 'success' ? 'checkmark-circle' : 'information-circle'}
              size={20}
              color={tone === 'success' ? colors.success : colors.onNavyMuted}
            />
            <Txt variant="body" weight="medium" color="#FFFFFF" style={{ flex: 1 }}>
              {msg}
            </Txt>
          </View>
        </Animated.View>
      )}
    </ToastContext.Provider>
  );
}

export const useToast = () => useContext(ToastContext);
