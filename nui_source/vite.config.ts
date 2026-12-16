import { defineConfig } from "vite";

export default defineConfig({
    base: "./",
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
