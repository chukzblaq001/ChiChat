'use client';

import { useState } from "react";
import Link from "next/link";
import { Home, Compass, MessageCircle, Users, Bell, Wallet, Bookmark, UserRound, Search, Image as ImageIcon, Video, Smile, Heart, MessageSquare, Share2, MoreHorizontal, Plus, Sun, Moon, Menu, X, Settings, Hash } from "lucide-react";

type Post = { id: number; name: string; handle: string; time: string; text: string; likes: number; comments: number };
const starterPosts: Post[] = [
  { id: 1, name: "ChiChat Team", handle: "@chichat", time: "Just now", text: "Welcome to ChiChat! A new space to connect, communicate, create and grow together. 🚀", likes: 128, comments: 24 },
  { id: 2, name: "Sarah Johnson", handle: "@sarahj", time: "18 minutes ago", text: "Great things happen when people come together to share ideas and build communities. What are you working on today? 💜", likes: 56, comments: 12 },
  { id: 3, name: "David Okafor", handle: "@davidcreates", time: "42 minutes ago", text: "Just launched my new creative community. Looking forward to meeting other creators here!", likes: 34, comments: 8 },
];
const navItems = [
  { label: "Home", icon: Home }, { label: "Explore", icon: Compass },
  { label: "Messages", icon: MessageCircle }, { label: "Communities", icon: Users },
  { label: "Notifications", icon: Bell }, { label: "Wallet", icon: Wallet },
  { label: "Bookmarks", icon: Bookmark },
];

export default function HomePage() {
  const [theme, setTheme] = useState<"light" | "dark">("dark");
  const [active, setActive] = useState("Home");
  const [draft, setDraft] = useState("");
  const [posts, setPosts] = useState(starterPosts);
  const [liked, setLiked] = useState<number[]>([]);
  const [mobileOpen, setMobileOpen] = useState(false);
  const [search, setSearch] = useState("");

  function publish() {
    if (!draft.trim()) return;
    setPosts([{ id: Date.now(), name: "You", handle: "@you", time: "Just now", text: draft.trim(), likes: 0, comments: 0 }, ...posts]);
    setDraft("");
    setActive("Home");
  }

  const filteredPosts = posts.filter(post => (post.text + post.name + post.handle).toLowerCase().includes(search.toLowerCase()));

  return (
    <main className={`app ${theme}`}>
      <header className="topbar">
        <button className="mobile-menu icon-button" aria-label="Toggle navigation" onClick={() => setMobileOpen(!mobileOpen)}>{mobileOpen ? <X /> : <Menu />}</button>
        <button className="brand" onClick={() => setActive("Home")}><span className="brand-icon">∞</span><span>ChiChat</span></button>
        <label className="search-box"><Search size={17}/><input value={search} onChange={event => setSearch(event.target.value)} placeholder="Search ChiChat"/></label>
        <div className="top-actions">
          <button className="icon-button" aria-label="Toggle theme" onClick={() => setTheme(theme === "dark" ? "light" : "dark")}>{theme === "dark" ? <Sun/> : <Moon/>}</button>
          <button className="icon-button" aria-label="Notifications" onClick={() => setActive("Notifications")}><Bell/></button>
          <Link className="auth-top-link" href="/login">Sign in</Link><Link className="auth-top-button" href="/signup">Join ChiChat</Link><button className="avatar" aria-label="Your profile" onClick={() => setActive("Profile")}>Y</button>
        </div>
      </header>

      <div className="layout">
        <aside className={`sidebar ${mobileOpen ? "sidebar-open" : ""}`}>
          <p className="eyebrow sidebar-label">MENU</p>
          {navItems.map(({ label, icon: Icon }) => <button key={label} className={`nav-item ${active === label ? "selected" : ""}`} onClick={() => { setActive(label); setMobileOpen(false); }}><Icon size={19}/><span>{label}</span></button>)}
          <div className="sidebar-rule"/>
          <button className={`nav-item ${active === "Profile" ? "selected" : ""}`} onClick={() => setActive("Profile")}><UserRound size={19}/><span>Profile</span></button>
          <button className={`nav-item ${active === "Settings" ? "selected" : ""}`} onClick={() => setActive("Settings")}><Settings size={19}/><span>Settings</span></button>
          <div className="sidebar-promo"><div className="promo-symbol">∞</div><strong>Your world, connected.</strong><p>Find your people and build something meaningful.</p><button onClick={() => setActive("Explore")}>Explore ChiChat</button></div>
          <p className="sidebar-foot"><span/> All systems operational</p>
        </aside>

        <section className="feed">
          <div className="mobile-title">{active}<span>YOUR SOCIAL SPACE</span></div>
          {active === "Home" && <>
            <div className="page-heading"><div><span className="eyebrow">YOUR SOCIAL SPACE</span><h1>Home feed</h1><p>Catch up with what’s happening in your world.</p></div><button className="soft-button" onClick={() => setActive("Explore")}><Compass size={16}/> Discover</button></div>
            <div className="composer panel"><div className="composer-top"><div className="avatar">Y</div><textarea value={draft} onChange={event => setDraft(event.target.value)} placeholder="What's happening in your world?"/></div><div className="composer-bottom"><div className="composer-tools"><button aria-label="Add image"><ImageIcon/></button><button aria-label="Add video"><Video/></button><button aria-label="Add emoji"><Smile/></button></div><button className="primary-button" disabled={!draft.trim()} onClick={publish}><Plus size={16}/> Publish</button></div></div>
            <div className="feed-tabs"><button className="active">For you</button><button onClick={() => setActive("Explore")}>Following</button></div>
            <div className="posts">{filteredPosts.map(post => <article className="post panel" key={post.id}><div className="post-head"><div className="avatar">{post.name[0]}</div><div className="author"><strong>{post.name}</strong><span>{post.handle} · {post.time}</span></div><button className="icon-button more" aria-label="More post actions"><MoreHorizontal/></button></div><p className="post-text">{post.text}</p><div className="post-actions"><button className={liked.includes(post.id) ? "liked" : ""} onClick={() => setLiked(old => old.includes(post.id) ? old.filter(id => id !== post.id) : [...old, post.id])}><Heart size={18} fill={liked.includes(post.id) ? "currentColor" : "none"}/>{post.likes + (liked.includes(post.id) ? 1 : 0)}</button><button onClick={() => setActive("Messages")}><MessageSquare size={18}/>{post.comments}</button><button onClick={() => setActive("Explore")}><Share2 size={18}/>Share</button></div></article>)}</div>
          </>}
          {active === "Explore" && <><div className="page-heading"><div><span className="eyebrow">FIND YOUR PEOPLE</span><h1>Explore</h1><p>Discover conversations, creators and communities.</p></div></div><div className="panel content-panel"><h2>Trending topics</h2>{["Technology","Entrepreneurship","Music","Community","Creativity"].map((topic, index) => <div className="trend" key={topic}><Hash size={17}/><strong>{topic}</strong><span>{(2.4 - index * .31).toFixed(1)}k posts</span></div>)}</div></>}
          {active === "Communities" && <><div className="page-heading"><div><span className="eyebrow">BELONG TO SOMETHING</span><h1>Communities</h1><p>Find people who share your interests.</p></div><button className="primary-button" onClick={() => alert("Community creation will be enabled when the backend is connected.")}><Plus size={16}/> Create</button></div><div className="community-grid">{[["Tech & Innovation","2,400 members","💡"],["Business Network","1,800 members","📈"],["Creative Minds","960 members","🎨"],["Music Lovers","3,200 members","🎵"]].map(([name, members, emoji]) => <article className="panel community-card" key={name}><div>{emoji}</div><h3>{name}</h3><p>{members}</p><button className="soft-button">View community</button></article>)}</div></>}
          {active === "Messages" && <Empty icon={<MessageCircle/>} title="Your conversations start here" body="Private and group conversations will appear here when messaging is connected."/>}
          {active === "Notifications" && <Empty icon={<Bell/>} title="You’re all caught up" body="Likes, comments, follows and community updates will appear here."/>}
          {active === "Wallet" && <div className="panel content-panel wallet"><span className="eyebrow">CHICHAT WALLET</span><h1>₦0.00</h1><span className="status">Coming in a future release</span><p>Wallet transfers will be enabled after payment integration, identity checks and compliance setup.</p></div>}
          {active === "Bookmarks" && <Empty icon={<Bookmark/>} title="Save things for later" body="Posts you bookmark will be collected here."/>}
          {active === "Profile" && <div className="panel content-panel profile"><div className="profile-cover"/><div className="avatar profile-avatar">Y</div><h2>Your profile</h2><p>@you · New to ChiChat</p><div className="profile-stats"><span><b>0</b> Following</span><span><b>0</b> Followers</span><span><b>{posts.filter(post => post.name === "You").length}</b> Posts</span></div></div>}
          {active === "Settings" && <div className="panel content-panel"><span className="eyebrow">PREFERENCES</span><h1>Settings</h1><div className="setting-row"><div><strong>Appearance</strong><p>Choose how ChiChat looks.</p></div><button className="soft-button" onClick={() => setTheme(theme === "dark" ? "light" : "dark")}>{theme === "dark" ? <Sun size={16}/> : <Moon size={16}/>} Switch to {theme === "dark" ? "light" : "dark"} mode</button></div></div>}
        </section>

        <aside className="rightbar">
          <div className="panel welcome-card"><span className="eyebrow">WELCOME TO CHICHAT</span><h2>Your world,<br/>connected.</h2><p>Meet people, share ideas and grow together.</p><span className="welcome-mark">∞</span></div>
          <div className="panel side-panel"><div className="side-panel-title"><h3>Suggested communities</h3><button onClick={() => setActive("Communities")}>See all</button></div>{[["💻","Tech Hub","1.8k members"],["🚀","Founders Circle","920 members"],["🎨","Design Collective","740 members"]].map(([emoji, name, members]) => <div className="suggestion" key={name}><span className="suggestion-icon">{emoji}</span><div><strong>{name}</strong><small>{members}</small></div><button onClick={() => setActive("Communities")}>+</button></div>)}</div>
          <div className="panel side-panel"><div className="side-panel-title"><h3>People to discover</h3><button onClick={() => setActive("Explore")}>Explore</button></div>{[["A","Amara Eze","Creator"],["J","James Cole","Designer"],["M","Maya Bello","Entrepreneur"]].map(([initial, name, role]) => <div className="suggestion" key={name}><span className="avatar small-avatar">{initial}</span><div><strong>{name}</strong><small>{role}</small></div><button onClick={() => setActive("Explore")}>+</button></div>)}</div>
          <p className="legal-note">About · Privacy · Terms · Help<br/>© 2026 ChiChat</p>
        </aside>
      </div>
      <nav className="mobile-nav">{navItems.slice(0, 5).map(({ label, icon: Icon }) => <button key={label} className={active === label ? "active" : ""} onClick={() => setActive(label)}><Icon size={19}/><span>{label}</span></button>)}</nav>
    </main>
  );
}

function Empty({ icon, title, body }: { icon: React.ReactNode; title: string; body: string }) {
  return <div className="panel empty-state"><div className="empty-icon">{icon}</div><h2>{title}</h2><p>{body}</p></div>;
}
