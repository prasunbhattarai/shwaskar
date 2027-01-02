import react from '@vitejs/plugin-react'
import { defineConfig, loadEnv } from 'vite'

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), 'SHWASKAR_')
  const proxy = { '/api': { target: env.SHWASKAR_API || 'http://127.0.0.1:8000', changeOrigin: true } }
  return {
    plugins: [react()],
    server: { port: 5173, proxy },
    preview: { proxy },
    build: { assetsInlineLimit: 0 },
  }
})
