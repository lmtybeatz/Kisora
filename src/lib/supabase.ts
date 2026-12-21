import { createClient } from "@supabase/supabase-js";

const runtimeConfig = typeof window !== "undefined" ? window.__KISORA_CONFIG__ : undefined;
const url = runtimeConfig?.supabaseUrl || (import.meta.env.VITE_SUPABASE_URL as string | undefined);
const key = runtimeConfig?.supabasePublishableKey || (import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY as string | undefined);

export const configured = Boolean(url && key && !key.includes("YOUR_"));
export const supabase = createClient(url || "https://placeholder.supabase.co", key || "placeholder", {
  auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true },
});
