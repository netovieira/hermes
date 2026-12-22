/**
 * Snapshot dos apps instalados no MacBook de desenvolvimento (pt-BR), coletado em
 * 2026-12-22 com `scripts/mac/list-installed-apps.py` para alimentar o MockEngine.
 * No motor real o catálogo vem do Mac conectado (LaunchServices + pastas de
 * aplicativos), incluindo Finder e Lixeira.
 *
 * O glifo é neutro (ícone Lucide), não o ícone real do app — sem assets de marca.
 * Para regerar: rode o script no Mac e converta o JSON para esta forma
 * (id/name/bundleId/path/version/category/source/glyph/running).
 */
import type { InstalledApp } from '@/domain/apps/installed-app';

export const DEMO_MAC_APPS: InstalledApp[] = [
  {
    id: 'com.apple.dt.Devices', name: 'Device Hub', bundleId: 'com.apple.dt.Devices',
    path: '/Applications/Xcode.app/Contents/Applications/DeviceHub.app', version: '27.3',
    category: 'emulator', source: 'system', glyph: 'emulator', running: false,
  },
  {
    id: 'com.apple.finder', name: 'Finder', bundleId: 'com.apple.finder',
    path: '/System/Library/CoreServices/Finder.app', version: '27.2',
    category: 'special', source: 'special', glyph: 'finder', running: true,
  },
  {
    id: 'special.trash', name: 'Lixeira', bundleId: null,
    path: '~/.Trash', version: null,
    category: 'special', source: 'special', glyph: 'trash', running: false,
  },
  {
    id: 'ai.storyteller.artcraft-launcher', name: 'ArtCraft Launcher', bundleId: 'ai.storyteller.artcraft-launcher',
    path: '/Applications/ArtCraft Launcher.app', version: '0.20.3',
    category: 'media', source: 'applications', glyph: 'photo', running: false,
  },
  {
    id: 'ai.storyteller.cadcraft', name: 'CADCraft', bundleId: 'ai.storyteller.cadcraft',
    path: '/Applications/CADCraft.app', version: '0.20.1',
    category: 'productivity', source: 'applications', glyph: 'editor', running: false,
  },
  {
    id: 'ai.storyteller.gridcraft', name: 'GridCraft', bundleId: 'ai.storyteller.gridcraft',
    path: '/Applications/GridCraft.app', version: '0.19.1',
    category: 'productivity', source: 'applications', glyph: 'notes', running: false,
  },
  {
    id: 'com.crystalidea.macsfancontrol', name: 'Macs Fan Control', bundleId: 'com.crystalidea.macsfancontrol',
    path: '/Applications/Macs Fan Control.app', version: '1.5.23',
    category: 'utilities', source: 'applications', glyph: 'utility', running: true,
  },
  {
    id: 'local.nova-roma', name: 'Nova Roma', bundleId: null,
    path: '~/Applications/Nova Roma.app', version: null,
    category: 'utilities', source: 'applications', glyph: 'utility', running: false,
  },
  {
    id: 'ai.storyteller.pdfcraft', name: 'PdfCraft', bundleId: 'ai.storyteller.pdfcraft',
    path: '/Applications/PdfCraft.app', version: '0.22.0',
    category: 'productivity', source: 'applications', glyph: 'editor', running: false,
  },
  {
    id: 'com.daigangames.pokemonprototype', name: 'Pokémon Battle Advanced', bundleId: 'com.daigangames.pokemonprototype',
    path: '/Applications/PokemonBattleAdvanced.app', version: '1.0.0',
    category: 'games', source: 'applications', glyph: 'game', running: false,
  },
  {
    id: 'com.qoder.app', name: 'Qoder', bundleId: 'com.qoder.app',
    path: '/Applications/Qoder.app', version: '0.5.17',
    category: 'development', source: 'applications', glyph: 'code', running: false,
  },
  {
    id: 'com.apple.Safari', name: 'Safari', bundleId: 'com.apple.Safari',
    path: '/Applications/Safari.app', version: '27.2',
    category: 'browser', source: 'applications', glyph: 'browser', running: false,
  },
  {
    id: 'ai.storyteller.soundcraft', name: 'SoundCraft', bundleId: 'ai.storyteller.soundcraft',
    path: '/Applications/SoundCraft.app', version: '0.20.1',
    category: 'media', source: 'applications', glyph: 'music', running: false,
  },
  {
    id: 'com.valvesoftware.steam', name: 'Steam', bundleId: 'com.valvesoftware.steam',
    path: '/Applications/Steam.app', version: null,
    category: 'games', source: 'applications', glyph: 'game', running: false,
  },
  {
    id: 'io.tailscale.ipn.macsys', name: 'Tailscale', bundleId: 'io.tailscale.ipn.macsys',
    path: '/Applications/Tailscale.app', version: '1.104.4',
    category: 'utilities', source: 'applications', glyph: 'network', running: false,
  },
  {
    id: 'local.timberborn', name: 'Timberborn', bundleId: null,
    path: '~/Applications/Timberborn.app', version: null,
    category: 'utilities', source: 'applications', glyph: 'utility', running: false,
  },
  {
    id: 'net.whatsapp.WhatsApp', name: 'WhatsApp', bundleId: 'net.whatsapp.WhatsApp',
    path: '/Applications/WhatsApp.app', version: '26.49.75',
    category: 'communication', source: 'applications', glyph: 'message', running: false,
  },
  {
    id: 'ai.storyteller.wordcraft', name: 'WordCraft', bundleId: 'ai.storyteller.wordcraft',
    path: '/Applications/WordCraft.app', version: '0.19.1',
    category: 'productivity', source: 'applications', glyph: 'editor', running: false,
  },
  {
    id: 'com.apple.dt.Xcode', name: 'Xcode', bundleId: 'com.apple.dt.Xcode',
    path: '/Applications/Xcode.app', version: '27.3',
    category: 'development', source: 'applications', glyph: 'code', running: false,
  },
  {
    id: 'com.apple.AccessibilityInspector', name: 'Accessibility Inspector', bundleId: 'com.apple.AccessibilityInspector',
    path: '/Applications/Xcode.app/Contents/Applications/Accessibility Inspector.app', version: '5.0',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.systempreferences', name: 'Ajustes', bundleId: 'com.apple.systempreferences',
    path: '/System/Applications/System Settings.app', version: '1.0',
    category: 'system', source: 'system', glyph: 'settings', running: false,
  },
  {
    id: 'com.apple.Stickies', name: 'Anotações', bundleId: 'com.apple.Stickies',
    path: '/System/Applications/Stickies.app', version: '10.3',
    category: 'productivity', source: 'system', glyph: 'notes', running: false,
  },
  {
    id: 'com.apple.AppStore', name: 'App Store', bundleId: 'com.apple.AppStore',
    path: '/System/Applications/App Store.app', version: '3.0',
    category: 'system', source: 'system', glyph: 'store', running: false,
  },
  {
    id: 'com.apple.apps.launcher', name: 'Apps', bundleId: 'com.apple.apps.launcher',
    path: '/System/Applications/Apps.app', version: '1.0',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.MigrateAssistant', name: 'Assistente de Migração', bundleId: 'com.apple.MigrateAssistant',
    path: '/System/Applications/Utilities/Migration Assistant.app', version: '27.2',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.shortcuts', name: 'Atalhos', bundleId: 'com.apple.shortcuts',
    path: '/System/Applications/Shortcuts.app', version: '10.0',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.Automator', name: 'Automator', bundleId: 'com.apple.Automator',
    path: '/System/Applications/Automator.app', version: '2.10',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.stocks', name: 'Bolsa', bundleId: 'com.apple.stocks',
    path: '/System/Applications/Stocks.app', version: '8.0',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.findmy', name: 'Buscar', bundleId: 'com.apple.findmy',
    path: '/System/Applications/FindMy.app', version: '5.0',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.calculator', name: 'Calculadora', bundleId: 'com.apple.calculator',
    path: '/System/Applications/Calculator.app', version: '12.0',
    category: 'utilities', source: 'system', glyph: 'calculator', running: false,
  },
  {
    id: 'com.apple.iCal', name: 'Calendário', bundleId: 'com.apple.iCal',
    path: '/System/Applications/Calendar.app', version: '27.0',
    category: 'productivity', source: 'system', glyph: 'calendar', running: false,
  },
  {
    id: 'com.apple.Image_Capture', name: 'Captura de Imagem', bundleId: 'com.apple.Image_Capture',
    path: '/System/Applications/Image Capture.app', version: '8.0',
    category: 'media', source: 'system', glyph: 'photo', running: false,
  },
  {
    id: 'com.apple.screenshot.launcher', name: 'Captura de Tela', bundleId: 'com.apple.screenshot.launcher',
    path: '/System/Applications/Utilities/Screenshot.app', version: '1.0',
    category: 'utilities', source: 'system', glyph: 'photo', running: false,
  },
  {
    id: 'com.apple.Home', name: 'Casa', bundleId: 'com.apple.Home',
    path: '/System/Applications/Home.app', version: '11.0',
    category: 'utilities', source: 'system', glyph: 'home', running: false,
  },
  {
    id: 'com.apple.FontBook', name: 'Catálogo de Fontes', bundleId: 'com.apple.FontBook',
    path: '/System/Applications/Font Book.app', version: '11.0',
    category: 'productivity', source: 'system', glyph: 'book', running: false,
  },
  {
    id: 'com.apple.printcenter', name: 'Central de Impressão', bundleId: 'com.apple.printcenter',
    path: '/System/Applications/Utilities/Print Center.app', version: '1.0',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.ScreenSharing', name: 'Compartilhamento de Tela', bundleId: 'com.apple.ScreenSharing',
    path: '/System/Applications/Utilities/Screen Sharing.app', version: '7.1',
    category: 'utilities', source: 'system', glyph: 'network', running: false,
  },
  {
    id: 'com.apple.audio.AudioMIDISetup', name: 'Configuração de Áudio e MIDI', bundleId: 'com.apple.audio.AudioMIDISetup',
    path: '/System/Applications/Utilities/Audio MIDI Setup.app', version: '3.9',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.Console', name: 'Console', bundleId: 'com.apple.Console',
    path: '/System/Applications/Utilities/Console.app', version: '1.1',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.AddressBook', name: 'Contatos', bundleId: 'com.apple.AddressBook',
    path: '/System/Applications/Contacts.app', version: '14.0',
    category: 'communication', source: 'system', glyph: 'message', running: false,
  },
  {
    id: 'com.apple.CreateML', name: 'Create ML', bundleId: 'com.apple.CreateML',
    path: '/Applications/Xcode.app/Contents/Applications/Create ML.app', version: '6.2',
    category: 'development', source: 'system', glyph: 'code', running: false,
  },
  {
    id: 'com.apple.helpviewer', name: 'Dicas', bundleId: 'com.apple.helpviewer',
    path: '/System/Applications/Tips.app', version: '27.2',
    category: 'productivity', source: 'system', glyph: 'book', running: false,
  },
  {
    id: 'com.apple.Dictionary', name: 'Dicionário', bundleId: 'com.apple.Dictionary',
    path: '/System/Applications/Dictionary.app', version: '2.3.0',
    category: 'productivity', source: 'system', glyph: 'book', running: false,
  },
  {
    id: 'com.apple.journal', name: 'Diário', bundleId: 'com.apple.journal',
    path: '/System/Applications/Journal.app', version: '3.0',
    category: 'productivity', source: 'system', glyph: 'notes', running: false,
  },
  {
    id: 'com.apple.ScriptEditor2', name: 'Editor de Scripts', bundleId: 'com.apple.ScriptEditor2',
    path: '/System/Applications/Utilities/Script Editor.app', version: '2.11',
    category: 'development', source: 'system', glyph: 'code', running: false,
  },
  {
    id: 'com.apple.TextEdit', name: 'Editor de Texto', bundleId: 'com.apple.TextEdit',
    path: '/System/Applications/TextEdit.app', version: '1.21',
    category: 'productivity', source: 'system', glyph: 'editor', running: true,
  },
  {
    id: 'com.apple.ScreenContinuity', name: 'Espelhamento do iPhone', bundleId: 'com.apple.ScreenContinuity',
    path: '/System/Applications/iPhone Mirroring.app', version: '2.1',
    category: 'communication', source: 'system', glyph: 'phone', running: false,
  },
  {
    id: 'com.apple.FaceTime', name: 'FaceTime', bundleId: 'com.apple.FaceTime',
    path: '/System/Applications/FaceTime.app', version: '36',
    category: 'communication', source: 'system', glyph: 'message', running: false,
  },
  {
    id: 'com.apple.FileMerge', name: 'FileMerge', bundleId: 'com.apple.FileMerge',
    path: '/Applications/Xcode.app/Contents/Applications/FileMerge.app', version: '2.11',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.Photos', name: 'Fotos', bundleId: 'com.apple.Photos',
    path: '/System/Applications/Photos.app', version: '12.0',
    category: 'media', source: 'system', glyph: 'photo', running: false,
  },
  {
    id: 'com.apple.freeform', name: 'Freeform', bundleId: 'com.apple.freeform',
    path: '/System/Applications/Freeform.app', version: '5.1',
    category: 'productivity', source: 'system', glyph: 'notes', running: false,
  },
  {
    id: 'com.apple.grapher', name: 'Grapher', bundleId: 'com.apple.grapher',
    path: '/System/Applications/Utilities/Grapher.app', version: '2.8',
    category: 'productivity', source: 'system', glyph: 'book', running: false,
  },
  {
    id: 'com.apple.VoiceMemos', name: 'Gravador', bundleId: 'com.apple.VoiceMemos',
    path: '/System/Applications/VoiceMemos.app', version: '4.0',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.IconComposer', name: 'Icon Composer', bundleId: 'com.apple.IconComposer',
    path: '/Applications/Xcode.app/Contents/Applications/Icon Composer.app', version: '27.3',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.SystemProfiler', name: 'Informações do Sistema', bundleId: 'com.apple.SystemProfiler',
    path: '/System/Applications/Utilities/System Information.app', version: '11.0',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.dt.Instruments', name: 'Instruments', bundleId: 'com.apple.dt.Instruments',
    path: '/Applications/Xcode.app/Contents/Applications/Instruments.app', version: '27.3',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.BluetoothFileExchange', name: 'Intercâmbio de Arquivos Bluetooth', bundleId: 'com.apple.BluetoothFileExchange',
    path: '/System/Applications/Utilities/Bluetooth File Exchange.app', version: '9.0',
    category: 'utilities', source: 'system', glyph: 'network', running: false,
  },
  {
    id: 'com.apple.games', name: 'Jogos', bundleId: 'com.apple.games',
    path: '/System/Applications/Games.app', version: '1.0',
    category: 'games', source: 'system', glyph: 'game', running: false,
  },
  {
    id: 'com.apple.reminders', name: 'Lembretes', bundleId: 'com.apple.reminders',
    path: '/System/Applications/Reminders.app', version: '7.0',
    category: 'productivity', source: 'system', glyph: 'reminder', running: false,
  },
  {
    id: 'com.apple.iBooksX', name: 'Livros', bundleId: 'com.apple.iBooksX',
    path: '/System/Applications/Books.app', version: '9.0',
    category: 'media', source: 'system', glyph: 'book', running: false,
  },
  {
    id: 'com.apple.Magnifier', name: 'Lupa', bundleId: 'com.apple.Magnifier',
    path: '/System/Applications/Utilities/Magnifier.app', version: '1.0',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.mail', name: 'Mail', bundleId: 'com.apple.mail',
    path: '/System/Applications/Mail.app', version: '16.0',
    category: 'communication', source: 'system', glyph: 'mail', running: false,
  },
  {
    id: 'com.apple.Maps', name: 'Mapas', bundleId: 'com.apple.Maps',
    path: '/System/Applications/Maps.app', version: '3.0',
    category: 'productivity', source: 'system', glyph: 'map', running: false,
  },
  {
    id: 'com.apple.DigitalColorMeter', name: 'Medidor de Cor Digital', bundleId: 'com.apple.DigitalColorMeter',
    path: '/System/Applications/Utilities/Digital Color Meter.app', version: '6.12',
    category: 'productivity', source: 'system', glyph: 'editor', running: false,
  },
  {
    id: 'com.apple.MobileSMS', name: 'Mensagens', bundleId: 'com.apple.MobileSMS',
    path: '/System/Applications/Messages.app', version: '26.0',
    category: 'communication', source: 'system', glyph: 'message', running: false,
  },
  {
    id: 'com.apple.exposelauncher', name: 'Mission Control', bundleId: 'com.apple.exposelauncher',
    path: '/System/Applications/Mission Control.app', version: '1.2',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.ActivityMonitor', name: 'Monitor de Atividade', bundleId: 'com.apple.ActivityMonitor',
    path: '/System/Applications/Utilities/Activity Monitor.app', version: '10.14',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.Music', name: 'Música', bundleId: 'com.apple.Music',
    path: '/System/Applications/Music.app', version: '1.7.2',
    category: 'media', source: 'system', glyph: 'music', running: false,
  },
  {
    id: 'com.apple.news', name: 'News', bundleId: 'com.apple.news',
    path: '/System/Applications/News.app', version: '12.1',
    category: 'media', source: 'system', glyph: 'book', running: false,
  },
  {
    id: 'com.apple.Notes', name: 'Notas', bundleId: 'com.apple.Notes',
    path: '/System/Applications/Notes.app', version: '4.13',
    category: 'productivity', source: 'system', glyph: 'notes', running: false,
  },
  {
    id: 'com.apple.PhotoBooth', name: 'Photo Booth', bundleId: 'com.apple.PhotoBooth',
    path: '/System/Applications/Photo Booth.app', version: '13.1',
    category: 'media', source: 'system', glyph: 'photo', running: false,
  },
  {
    id: 'com.apple.GenerativePlaygroundApp', name: 'Playground', bundleId: 'com.apple.GenerativePlaygroundApp',
    path: '/System/Applications/Image Playground.app', version: '1.0',
    category: 'media', source: 'system', glyph: 'video', running: false,
  },
  {
    id: 'com.apple.podcasts', name: 'Podcasts', bundleId: 'com.apple.podcasts',
    path: '/System/Applications/Podcasts.app', version: '1.1.0',
    category: 'media', source: 'system', glyph: 'music', running: false,
  },
  {
    id: 'com.apple.Preview', name: 'Pré-Visualização', bundleId: 'com.apple.Preview',
    path: '/System/Applications/Preview.app', version: '11.0',
    category: 'productivity', source: 'system', glyph: 'editor', running: false,
  },
  {
    id: 'com.apple.QuickTimePlayerX', name: 'QuickTime Player', bundleId: 'com.apple.QuickTimePlayerX',
    path: '/System/Applications/QuickTime Player.app', version: '10.5',
    category: 'media', source: 'system', glyph: 'video', running: false,
  },
  {
    id: 'com.apple.clock', name: 'Relógio', bundleId: 'com.apple.clock',
    path: '/System/Applications/Clock.app', version: '1.1',
    category: 'utilities', source: 'system', glyph: 'clock', running: false,
  },
  {
    id: 'com.apple.Passwords', name: 'Senhas', bundleId: 'com.apple.Passwords',
    path: '/System/Applications/Passwords.app', version: '3.2',
    category: 'system', source: 'system', glyph: 'security', running: false,
  },
  {
    id: 'com.apple.campo', name: 'Siri', bundleId: 'com.apple.campo',
    path: '/System/Applications/Siri AI.app', version: '1.0',
    category: 'system', source: 'system', glyph: 'utility', running: true,
  },
  {
    id: 'com.apple.siri.launcher', name: 'Siri', bundleId: 'com.apple.siri.launcher',
    path: '/System/Applications/Siri.app', version: '1.0',
    category: 'system', source: 'system', glyph: 'utility', running: true,
  },
  {
    id: 'com.apple.mobilephone', name: 'Telefone', bundleId: 'com.apple.mobilephone',
    path: '/System/Applications/Phone.app', version: '1.0',
    category: 'communication', source: 'system', glyph: 'phone', running: false,
  },
  {
    id: 'com.apple.weather', name: 'Tempo', bundleId: 'com.apple.weather',
    path: '/System/Applications/Weather.app', version: '6.0',
    category: 'utilities', source: 'system', glyph: 'weather', running: false,
  },
  {
    id: 'com.apple.Terminal', name: 'Terminal', bundleId: 'com.apple.Terminal',
    path: '/System/Applications/Utilities/Terminal.app', version: '2.15',
    category: 'development', source: 'system', glyph: 'terminal', running: true,
  },
  {
    id: 'com.apple.backup.launcher', name: 'Time Machine', bundleId: 'com.apple.backup.launcher',
    path: '/System/Applications/Time Machine.app', version: '1.3',
    category: 'utilities', source: 'system', glyph: 'disk', running: false,
  },
  {
    id: 'com.apple.TV', name: 'TV', bundleId: 'com.apple.TV',
    path: '/System/Applications/TV.app', version: '1.7.2',
    category: 'media', source: 'system', glyph: 'video', running: false,
  },
  {
    id: 'com.apple.airport.airportutility', name: 'Utilitário AirPort', bundleId: 'com.apple.airport.airportutility',
    path: '/System/Applications/Utilities/AirPort Utility.app', version: '6.3.9',
    category: 'utilities', source: 'system', glyph: 'network', running: false,
  },
  {
    id: 'com.apple.ColorSyncUtility', name: 'Utilitário ColorSync', bundleId: 'com.apple.ColorSyncUtility',
    path: '/System/Applications/Utilities/ColorSync Utility.app', version: '12.2.0',
    category: 'productivity', source: 'system', glyph: 'editor', running: false,
  },
  {
    id: 'com.apple.DiskUtility', name: 'Utilitário de Disco', bundleId: 'com.apple.DiskUtility',
    path: '/System/Applications/Utilities/Disk Utility.app', version: '22.7',
    category: 'utilities', source: 'system', glyph: 'disk', running: false,
  },
  {
    id: 'com.apple.VoiceOverUtility', name: 'Utilitário do VoiceOver', bundleId: 'com.apple.VoiceOverUtility',
    path: '/System/Applications/Utilities/VoiceOver Utility.app', version: '10',
    category: 'utilities', source: 'system', glyph: 'utility', running: false,
  },
  {
    id: 'com.apple.Chess', name: 'Xadrez', bundleId: 'com.apple.Chess',
    path: '/System/Applications/Chess.app', version: '3.18',
    category: 'games', source: 'system', glyph: 'game', running: false,
  },
];
