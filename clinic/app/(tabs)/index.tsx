import { Pressable, StyleSheet } from 'react-native';

import EditScreenInfo from '@/components/EditScreenInfo';
import { Text, View } from '@/components/Themed';

export default function TabOneScreen() {
  return (
    <View style={styles.container}>
      <Text style={styles.title}>Tab One</Text>
      <View style={styles.separator} lightColor="#eee" darkColor="#222" />
      <EditScreenInfo path="app/(tabs)/index.tsx" />
      <Pressable
        onPress={() => {
          // eslint-disable-next-line no-alert
          alert('This is a button!');
        }}
        
        >
        <Text style={styles.buttonText}>Press Me</Text>
      </Pressable>
    </View>
  );
}

const styles = StyleSheet.create({
  buttonText: {
    fontSize: 18,
    color: '#007AFF',
    marginTop: 20,
  },
  container: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: '#fff',
  },
  title: {
    color: '#000',
    fontSize: 20,
    fontWeight: 'bold',
    height: 40,
  },
  separator: {
    backgroundColor: '#000',
    marginVertical: 30,
    height: 40,
    width: '80%',
  },
});
