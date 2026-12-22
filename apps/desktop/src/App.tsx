import { HermesProvider } from '@/application/hermes-context';
import { NavigationProvider, useNavigation } from '@/application/navigation';
import { SettingsProvider } from '@/application/settings-context';
import { TooltipProvider } from '@/components/ui/tooltip';
import { AppsScreen } from '@/features/apps/apps-screen';
import { DevicesScreen } from '@/features/devices/devices-screen';
import { SettingsScreen } from '@/features/settings/settings-screen';
import { ShareScreen } from '@/features/share/share-screen';
import { AppShell } from '@/features/shell/app-shell';
import { StreamsScreen } from '@/features/streams/streams-screen';
import { TransfersScreen } from '@/features/transfers/transfers-screen';
import { WindowsScreen } from '@/features/windows/windows-screen';

/** Seleciona a tela conforme a rota ativa (hash). */
function ActiveScreen() {
  const { route } = useNavigation();
  switch (route) {
    case 'devices':
      return <DevicesScreen />;
    case 'apps':
      return <AppsScreen />;
    case 'windows':
      return <WindowsScreen />;
    case 'streams':
      return <StreamsScreen />;
    case 'share':
      return <ShareScreen />;
    case 'transfers':
      return <TransfersScreen />;
    case 'settings':
      return <SettingsScreen />;
  }
}

export default function App() {
  return (
    <SettingsProvider>
      <HermesProvider>
        <NavigationProvider>
          <TooltipProvider delayDuration={250}>
            <AppShell>
              <ActiveScreen />
            </AppShell>
          </TooltipProvider>
        </NavigationProvider>
      </HermesProvider>
    </SettingsProvider>
  );
}
