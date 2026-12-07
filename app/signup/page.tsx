'use client';

import Link from "next/link";
import { FormEvent, useState } from "react";
import { createClient } from "@/lib/supabase/client";

export default function SignupPage() {
  const [name,setName] = useState("");
  const [username,setUsername] = useState("");
  const [email,setEmail] = useState("");
  const [password,setPassword] = useState("");
  const [message,setMessage] = useState("");
  const [error,setError] = useState("");
  const [busy,setBusy] = useState(false);

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setError(""); setMessage(""); setBusy(true);
    try {
      const supabase = createClient();
      const { data, error } = await supabase.auth.signUp({
        email, password,
        options: { data: { display_name: name.trim(), username: username.trim().toLowerCase() } }
      });
      if (error) throw error;
      if (data.session) window.location.assign("/");
      else setMessage("Account created. Check your email to confirm your address, then sign in.");
    } catch (e) { setError(e instanceof Error ? e.message : "Unable to create account."); }
    finally { setBusy(false); }
  }

  return <main className="auth-page"><form className="auth-card" onSubmit={submit}>
    <Link className="auth-brand" href="/"><span className="brand-icon">∞</span> ChiChat</Link>
    <span className="eyebrow">JOIN THE COMMUNITY</span><h1>Create account</h1><p className="auth-muted">One account. A whole world to connect with.</p>
    <label>Display name<input required maxLength={60} value={name} onChange={e=>setName(e.target.value)} placeholder="Your name"/></label>
    <label>Username<input required minLength={3} maxLength={24} pattern="[A-Za-z0-9_]+" value={username} onChange={e=>setUsername(e.target.value.replace(/\s/g,""))} placeholder="your_username"/><small>3–24 letters, numbers or underscores.</small></label>
    <label>Email address<input type="email" autoComplete="email" required value={email} onChange={e=>setEmail(e.target.value)} placeholder="you@example.com"/></label>
    <label>Password<input type="password" autoComplete="new-password" required minLength={8} value={password} onChange={e=>setPassword(e.target.value)} placeholder="At least 8 characters"/></label>
    {error && <p className="auth-error">{error}</p>}{message && <p className="auth-success">{message}</p>}
    <button className="primary-button auth-submit" disabled={busy}>{busy ? "Creating account…" : "Create account"}</button>
    <p className="auth-switch">Already have an account? <Link href="/login">Sign in</Link></p>
  </form></main>;
}
