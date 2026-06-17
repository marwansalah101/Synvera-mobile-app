import { NavigationContainer } from '@react-navigation/native';
import { createBottomTabNavigator } from '@react-navigation/bottom-tabs';
import { StatusBar } from 'expo-status-bar';
import { SafeAreaProvider } from 'react-native-safe-area-context';

import NavigationBar from './views/components/navigationbar';
import DashboardScreen from './views/pages/DashboardScreen';
import PatientsScreen from './views/pages/PatientsScreen';
import AppointmentsScreen from './views/pages/AppointmentsScreen';
import BillingScreen from './views/pages/BillingScreen';
import SettingsScreen from './views/pages/SettingsScreen';

const Tab = createBottomTabNavigator();

export default function App() {
  return (
    <SafeAreaProvider>
      <StatusBar style="light" backgroundColor="#0F2D5A" />
      <NavigationContainer>
        <Tab.Navigator
          tabBar={(props) => <NavigationBar {...props} />}
          screenOptions={{ headerShown: false }}
          initialRouteName="Dashboard"
        >
          <Tab.Screen name="Dashboard" component={DashboardScreen} />
          <Tab.Screen name="Patients" component={PatientsScreen} />
          <Tab.Screen name="Appointments" component={AppointmentsScreen} />
          <Tab.Screen name="Billing" component={BillingScreen} />
          <Tab.Screen name="Settings" component={SettingsScreen} />
        </Tab.Navigator>
      </NavigationContainer>
    </SafeAreaProvider>
  );
}
