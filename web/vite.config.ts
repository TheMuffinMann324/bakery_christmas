import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import tailwindcss from '@tailwindcss/vite'
import path from 'path'

export default defineConfig({
  base: './',
  plugins: [react(), tailwindcss()],
  resolve: { alias: { '@': path.resolve(import.meta.dirname, './src') } },
  build: {
    outDir: 'dist', emptyOutDir: true, chunkSizeWarningLimit: 800,
    // board.html: the tree's leaderboard, drawn on the chalkboard prop through a DUI
    rollupOptions: { input: { index: path.resolve(import.meta.dirname, 'index.html'), board: path.resolve(import.meta.dirname, 'board.html') } },
  },
})
