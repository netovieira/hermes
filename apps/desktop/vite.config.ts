import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import tailwindcss from '@tailwindcss/vite';

// Configuração do Vite para a casca Hermes.
// `base: './'` permite abrir o build a partir de qualquer subcaminho (inclusive
// dentro de um WebView no app nativo, nas fases seguintes).
export default defineConfig({
  base: './',
  plugins: [react(), tailwindcss()],
  resolve: {
    alias: {
      '@': decodeURIComponent(new URL('./src', import.meta.url).pathname),
    },
  },
  server: {
    host: true,
    port: 5173,
  },
});
