import { CapacitorConfig } from '@capacitor/cli';

const config: CapacitorConfig = {
  appId: 'com.swamini.astro',
  appName: 'Swamini Astro Consultancy',
  webDir: 'dist',
  server: {
    androidScheme: 'https'
  }
};

export default config;
