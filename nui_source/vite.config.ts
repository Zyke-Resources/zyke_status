import react from "@vitejs/plugin-react";
import { defineConfig } from "vite";

export default defineConfig({
    plugins: [react()],
    base: "./",
    // The dev page reads ../locales/en.lua
    server: { fs: { allow: [".."] } },
    build: {
        outDir: "./../nui",
        emptyOutDir: true,
        assetsDir: "",
        target: "es2020",
        rollupOptions: {
            output: {
                entryFileNames: "[name].js",
                chunkFileNames: "[name].js",
                assetFileNames: "[name].[ext]",
            },
        },
    },
});
