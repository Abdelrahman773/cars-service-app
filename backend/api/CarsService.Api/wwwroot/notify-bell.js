/*
 * Notifications bell for the TEST pages (chat-test.html, admin-test.html). Not the real front end.
 *
 *   NotifyBell.mount(headerElement, {
 *     headers: { "X-Test-As": "provider" } or { Authorization: "Bearer ..." },
 *     hubQuery: "?as=provider"            (test users)  or
 *     accessToken: () => token            (real login)
 *   });
 *
 * Needs signalr.min.js on the page.
 */
(function () {
  const css = `
  .nb-wrap { position: relative; }
  .nb-btn { background: rgba(255,255,255,.15); color: #fff; border: 0; border-radius: 8px; padding: 6px 10px; cursor: pointer; font-size: 18px; position: relative; }
  .nb-count { position: absolute; top: -6px; inset-inline-end: -6px; background: #e03131; color: #fff; border-radius: 10px; font-size: 12px; padding: 0 6px; min-width: 18px; text-align: center; }
  .nb-panel { position: absolute; top: 40px; inset-inline-end: 0; width: 360px; max-height: 70vh; overflow-y: auto; background: #fff; color: #1d232b; border-radius: 10px; box-shadow: 0 8px 24px rgba(0,0,0,.18); z-index: 50; display: none; }
  .nb-panel.open { display: block; }
  .nb-head { display: flex; justify-content: space-between; align-items: center; padding: 10px 12px; border-bottom: 1px solid #eef1f3; font-weight: 700; }
  .nb-head button { background: none; border: 0; color: #1f5f8b; cursor: pointer; font: inherit; font-size: 13px; }
  .nb-item { padding: 10px 12px; border-bottom: 1px solid #f1f3f5; cursor: pointer; font-size: 14px; }
  .nb-item.unread { background: #e7f5ff; }
  .nb-item small { display: block; color: #6b7682; margin-top: 3px; }
  .nb-empty { padding: 16px; color: #6b7682; text-align: center; }
  .nb-toast { position: fixed; bottom: 18px; inset-inline-start: 18px; max-width: 380px; background: #1f5f8b; color: #fff; padding: 12px 14px; border-radius: 10px; box-shadow: 0 8px 24px rgba(0,0,0,.25); z-index: 60; opacity: 0; transform: translateY(10px); transition: all .25s; }
  .nb-toast.show { opacity: 1; transform: none; }
  .nb-toast b { display: block; margin-bottom: 3px; }`;

  const typeAr = {
    Booking: "حجز", ChatMessage: "رسالة", StoreStatus: "حالة المحل", Complaint: "شكوى",
    NewStore: "طلب محل جديد", NewComplaint: "شكوى جديدة"
  };
  const esc = (v) => String(v ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const when = (v) => new Date(v).toLocaleString("ar-EG", { hour: "2-digit", minute: "2-digit", day: "numeric", month: "short" });

  function mount(header, opts) {
    if (!document.getElementById("nb-style")) {
      const st = document.createElement("style");
      st.id = "nb-style"; st.textContent = css;
      document.head.appendChild(st);
    }

    const wrap = document.createElement("div");
    wrap.className = "nb-wrap";
    wrap.innerHTML = `
      <button class="nb-btn" title="الإشعارات">🔔<span class="nb-count" hidden>0</span></button>
      <div class="nb-panel">
        <div class="nb-head"><span>الإشعارات</span><button type="button" class="nb-all">علّم الكل مقروء</button></div>
        <div class="nb-list"><div class="nb-empty">...</div></div>
      </div>`;
    header.appendChild(wrap);

    const btn = wrap.querySelector(".nb-btn");
    const badge = wrap.querySelector(".nb-count");
    const panel = wrap.querySelector(".nb-panel");
    const list = wrap.querySelector(".nb-list");
    const toast = document.createElement("div");
    toast.className = "nb-toast";
    document.body.appendChild(toast);

    const headers = () => (typeof opts.headers === "function" ? opts.headers() : opts.headers);

    async function api(method, path) {
      const res = await fetch(path, { method, headers: headers() });
      const data = await res.json().catch(() => null);
      if (!res.ok) throw new Error(data?.message || `Error ${res.status}`);
      return data;
    }

    function setCount(n) {
      badge.textContent = n > 99 ? "99+" : n;
      badge.hidden = !n;
    }

    async function refreshCount() {
      try { setCount((await api("GET", "/api/notifications/unread-count")).unreadCount); } catch { /* ignore */ }
    }

    async function loadList() {
      try {
        const r = await api("GET", "/api/notifications?pageSize=30");
        list.innerHTML = r.items.length
          ? r.items.map((n) => `
              <div class="nb-item ${n.isRead ? "" : "unread"}" data-id="${n.notificationId}">
                ${esc(n.message)}
                <small>${typeAr[n.type] ? typeAr[n.type] + " · " : ""}${when(n.sentAt)}</small>
              </div>`).join("")
          : `<div class="nb-empty">مفيش إشعارات.</div>`;
      } catch (err) {
        list.innerHTML = `<div class="nb-empty">${esc(err.message)}</div>`;
      }
    }

    btn.onclick = async () => {
      panel.classList.toggle("open");
      if (panel.classList.contains("open")) await loadList();
    };
    document.addEventListener("click", (e) => { if (!wrap.contains(e.target)) panel.classList.remove("open"); });

    list.onclick = async (e) => {
      const item = e.target.closest(".nb-item");
      if (!item || !item.classList.contains("unread")) return;
      await api("PUT", `/api/notifications/${item.dataset.id}/read`).catch(() => {});
      item.classList.remove("unread");
      refreshCount();
    };
    wrap.querySelector(".nb-all").onclick = async () => {
      await api("PUT", "/api/notifications/read-all").catch(() => {});
      await Promise.all([loadList(), refreshCount()]);
    };

    let toastTimer;
    function showToast(n) {
      toast.innerHTML = `<b>🔔 ${esc(typeAr[n.type] || "إشعار جديد")}</b>${esc(n.message)}`;
      toast.classList.add("show");
      clearTimeout(toastTimer);
      toastTimer = setTimeout(() => toast.classList.remove("show"), 5000);
    }

    // live
    const hub = new signalR.HubConnectionBuilder()
      .withUrl("/hubs/notifications" + (opts.hubQuery || ""), opts.accessToken ? { accessTokenFactory: opts.accessToken } : {})
      .withAutomaticReconnect()
      .build();
    hub.on("NotificationReceived", (n) => {
      showToast(n);
      refreshCount();
      if (panel.classList.contains("open")) loadList();
    });
    hub.onreconnected(refreshCount);
    hub.start().catch(() => { /* the count still loads */ });

    refreshCount();
    return { refreshCount, loadList, stop: () => hub.stop() };
  }

  window.NotifyBell = { mount };
})();
