import React from "react";
import ReactDOM from "react-dom/client";
import "./styles.css";

declare global {
  interface Window {
    __KISORA_CONFIG__?: {
      supabaseUrl?: string;
      supabasePublishableKey?: string;
      configured?: boolean;
    };
  }
}

async function bootstrap() {
  try {
    const response = await fetch("/api/config", { cache: "no-store" });
    if (response.ok) {
      window.__KISORA_CONFIG__ = await response.json();
    }
  } catch {
    // The app renders its setup screen with a clear message if config is unavailable.
  }

  const { default: App } = await import("./App");
  ReactDOM.createRoot(document.getElementById("root")!).render(
    <React.StrictMode>
      <App />
    </React.StrictMode>,
  );
}

void bootstrap();
