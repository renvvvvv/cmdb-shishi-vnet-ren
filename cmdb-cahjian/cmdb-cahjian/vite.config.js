import { defineConfig } from 'vite';

export default defineConfig({
  base: './', // 使用相对路径，符合飞书插件要求
  server: {
    port: 3000,
    host: '0.0.0.0'
  },
  build: {
    outDir: 'dist',
    assetsDir: 'assets',
    rollupOptions: {
      output: {
        manualChunks: undefined
      }
    }
  }
});
