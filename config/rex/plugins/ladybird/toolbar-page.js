// Floating address bar for the Ladybird pane: back, forward, reload, address,
// zoom, move top/bottom, collapse, close. Injected by ladybird-pointer.mjs
// after every page load. It lives in a shadow root on <html>, outside the
// page's own tree. The address "field" is not an input: clicking it asks the
// bridge to open Rex's own prompt, which is where the typing happens. What the
// page can't do itself (zoom level, close) goes to the bridge through
// window.__lbq.
(() => {
  try {
    if (window.__lbBar) return;
    const init = window.__lbInit || {};
    const MARGIN = 12;
    const HEIGHT = 40;
    const LEVELS = [0.25, 0.33, 0.5, 0.67, 0.75, 0.8, 0.9, 1, 1.1, 1.25, 1.5, 1.75, 2, 2.5, 3, 4, 5];
    const queue = () => (window.__lbq = window.__lbq || []);

    let zoom = LEVELS.includes(init.zoom) ? init.zoom : 1;
    let collapsed = Boolean(init.collapsed);
    let bottom = init.position === "bottom";

    const host = document.createElement("div");
    host.id = "__lb-bar";
    host.setAttribute("data-react-grab-ignore", "true");
    host.style.cssText = "all:initial;position:fixed;z-index:2147483647;display:block;";
    const root = host.attachShadow({ mode: "open" });

    const icon = (paths) =>
      `<svg viewBox="0 0 16 16" width="16" height="16" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">${paths}</svg>`;
    const ICONS = {
      back: icon('<path d="M10 3 5 8l5 5"/>'),
      forward: icon('<path d="m6 3 5 5-5 5"/>'),
      reload: icon('<path d="M13 8a5 5 0 1 1-1.6-3.7"/><path d="M13 2.5V5h-2.5"/>'),
      minus: icon('<path d="M3.5 8h9"/>'),
      plus: icon('<path d="M3.5 8h9M8 3.5v9"/>'),
      close: icon('<path d="m4 4 8 8M12 4l-8 8"/>'),
      globe: icon('<circle cx="8" cy="8" r="5.5"/><path d="M2.5 8h11M8 2.5c2 1.8 2 9.2 0 11M8 2.5c-2 1.8-2 9.2 0 11"/>'),
      spinner: icon('<path d="M8 2v2.5M8 11.5V14M2 8h2.5M11.5 8H14M3.8 3.8l1.8 1.8M10.4 10.4l1.8 1.8M12.2 3.8l-1.8 1.8M5.6 10.4l-1.8 1.8"/>'),
      toBottom: icon('<path d="M8 2.5v8M4.5 7.5 8 11l3.5-3.5M3 13.5h10"/>'),
      toTop: icon('<path d="M8 13.5v-8M4.5 8.5 8 5l3.5 3.5M3 2.5h10"/>'),
      collapse: icon('<path d="m3.5 4 4 4-4 4M8.5 4l4 4-4 4"/>'),
      expand: icon('<path d="m12.5 4-4 4 4 4M7.5 4l-4 4 4 4"/>'),
    };

    root.innerHTML = `
      <style>
        *{box-sizing:border-box}
        .bar,.pill{background:#14161a;border:1px solid #2a2d35;box-shadow:0 6px 20px rgba(0,0,0,.45);
          font:13px/1 -apple-system,BlinkMacSystemFont,"Segoe UI",system-ui,sans-serif;color:#e6e8eb}
        .bar{display:flex;align-items:center;gap:4px;height:${HEIGHT}px;padding:0 6px;border-radius:12px}
        .pill{display:none;align-items:center;justify-content:center;width:${HEIGHT}px;height:${HEIGHT}px;border-radius:12px;padding:0}
        :host(.collapsed) .bar{display:none}
        :host(.collapsed) .pill{display:flex}
        button{all:unset;box-sizing:border-box;display:flex;align-items:center;justify-content:center;
          width:28px;height:28px;border-radius:8px;color:#c9ccd1;cursor:pointer;flex:none}
        button:hover{background:rgba(255,255,255,.09)}
        .pill button{width:100%;height:100%;border-radius:12px}
        .field{flex:1;min-width:0;display:flex;align-items:center;gap:8px;height:28px;padding:0 10px;
          background:#1f2228;border-radius:8px;color:#8b909a;cursor:text}
        .field:hover{background:#252931}
        .field svg{flex:none;width:14px;height:14px}
        .url{flex:1;min-width:0;color:#e6e8eb;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
        .level{width:46px;font-size:12px}
        .spin{display:none;width:28px;height:28px;align-items:center;justify-content:center;color:#c9ccd1;flex:none}
        .spin.on{display:flex}
        .spin svg{animation:lbspin 0.9s steps(8) infinite}
        @keyframes lbspin{to{transform:rotate(360deg)}}
        .sep{width:1px;height:16px;background:#2a2d35;margin:0 2px;flex:none}
      </style>
      <div class="bar">
        <button data-act="back" title="Back">${ICONS.back}</button>
        <button data-act="forward" title="Forward">${ICONS.forward}</button>
        <button data-act="reload" title="Reload">${ICONS.reload}</button>
        <div class="field" data-act="address" title="Go to…">${ICONS.globe}<span class="url"></span></div>
        <span class="spin">${ICONS.spinner}</span>
        <button data-act="zoomout" title="Zoom out">${ICONS.minus}</button>
        <button data-act="zoomreset" class="level" title="Reset zoom">100%</button>
        <button data-act="zoomin" title="Zoom in">${ICONS.plus}</button>
        <span class="sep"></span>
        <button data-act="position" title="Move bar">${ICONS.toBottom}</button>
        <button data-act="collapse" title="Collapse">${ICONS.collapse}</button>
        <button data-act="close" title="Close">${ICONS.close}</button>
      </div>
      <div class="pill"><button data-act="collapse" title="Show address bar">${ICONS.expand}</button></div>`;

    const $ = (selector) => root.querySelector(selector);
    const urlText = $(".url");
    const spinner = $(".spin");
    const levelButton = $(".level");
    const positionButton = $('[data-act="position"]');

    const syncAddress = () => {
      if (urlText.textContent !== location.href) urlText.textContent = location.href;
    };
    const syncLoading = () => spinner.classList.toggle("on", document.readyState !== "complete");

    // CSS zoom on <html> scales everything, including this bar and React
    // Grab's overlay, so those two are scaled back down.
    const apply = () => {
      const html = document.documentElement;
      html.style.zoom = zoom === 1 ? "" : String(zoom);
      const inverse = zoom === 1 ? "" : String(1 / zoom);
      host.style.zoom = inverse;
      for (const overlay of html.querySelectorAll(":scope > [data-react-grab]")) overlay.style.zoom = inverse;

      host.classList.toggle("collapsed", collapsed);
      // Expanded: spans the pane with a margin on each side. Collapsed: a
      // small pill in the same corner (right), so it stays out of the way.
      host.style.left = collapsed ? "auto" : `${MARGIN}px`;
      host.style.right = `${MARGIN}px`;
      host.style.top = bottom ? "auto" : `${MARGIN}px`;
      host.style.bottom = bottom ? `${MARGIN}px` : "auto";
      host.style.width = collapsed ? `${HEIGHT}px` : "auto";
      positionButton.innerHTML = bottom ? ICONS.toTop : ICONS.toBottom;
      positionButton.title = bottom ? "Move bar to top" : "Move bar to bottom";
      levelButton.textContent = `${Math.round(zoom * 100)}%`;
    };
    const report = () => queue().push({ type: "bar", collapsed, position: bottom ? "bottom" : "top" });
    const setZoom = (next) => {
      zoom = next;
      apply();
      queue().push({ type: "zoom", zoom });
    };
    const step = (direction) => {
      const at = LEVELS.findIndex((level) => level >= zoom - 1e-6);
      const index = direction > 0 ? (LEVELS[at] > zoom + 1e-6 ? at : at + 1) : at - 1;
      if (index >= 0 && index < LEVELS.length) setZoom(LEVELS[index]);
    };
    const toggleCollapsed = () => {
      collapsed = !collapsed;
      apply();
      report();
    };
    const togglePosition = () => {
      bottom = !bottom;
      apply();
      report();
    };

    const actions = {
      back: () => history.back(),
      forward: () => history.forward(),
      reload: () => {
        spinner.classList.add("on");
        location.reload();
      },
      address: () => queue().push({ type: "address" }),
      zoomin: () => step(1),
      zoomout: () => step(-1),
      zoomreset: () => setZoom(1),
      position: togglePosition,
      collapse: toggleCollapsed,
      close: () => queue().push({ type: "close" }),
    };
    root.addEventListener("click", (event) => {
      const target = event.target.closest?.("[data-act]");
      if (target) actions[target.dataset.act]();
    });

    document.documentElement.appendChild(host);
    // React Grab attaches its overlay later, on first use.
    new MutationObserver(() => apply()).observe(document.documentElement, { childList: true });
    document.addEventListener("readystatechange", syncLoading);
    window.addEventListener("load", syncLoading);
    window.addEventListener("popstate", syncAddress);
    window.addEventListener("hashchange", syncAddress);
    setInterval(syncAddress, 500);

    window.__lbBar = {
      zoomIn: () => step(1),
      zoomOut: () => step(-1),
      zoomReset: () => setZoom(1),
      toggleCollapsed,
      togglePosition,
    };
    apply();
    syncAddress();
    syncLoading();
  } catch (error) {
    window.__lbBarError = String((error && error.message) || error);
  }
})();
