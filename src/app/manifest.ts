import type { MetadataRoute } from "next";

export default function manifest(): MetadataRoute.Manifest {
  return {
    name: "Jotta Delivery",
    short_name: "Jotta",
    description: "Delivery das lojas do seu bairro.",
    lang: "pt-BR",
    start_url: "/",
    display: "standalone",
    background_color: "#F6F2EA",
    theme_color: "#1A1D23",
    icons: [
      { src: "/icons/icon-192.png", sizes: "192x192", type: "image/png" },
      { src: "/icons/icon-512.png", sizes: "512x512", type: "image/png" },
      {
        src: "/icons/icon-maskable-512.png",
        sizes: "512x512",
        type: "image/png",
        purpose: "maskable",
      },
    ],
  };
}
