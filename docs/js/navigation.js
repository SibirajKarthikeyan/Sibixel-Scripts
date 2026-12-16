(() => {
  const navToggle = document.getElementById("nav-toggle");
  const primaryNav = document.getElementById("primary-nav");

  const setDrawerState = (open) => {
    if (!navToggle || !primaryNav) return;
    primaryNav.classList.toggle("is-open", open);
    navToggle.setAttribute("aria-expanded", String(open));
    document.body.style.overflow = open ? "hidden" : "";
  };

  if (navToggle && primaryNav) {
    navToggle.addEventListener("click", () => {
      const isOpen = !primaryNav.classList.contains("is-open");
      setDrawerState(isOpen);
    });

    primaryNav.querySelectorAll("a").forEach((link) => {
      link.addEventListener("click", () => setDrawerState(false));
    });

    document.addEventListener("keydown", (e) => {
      if (e.key === "Escape" && primaryNav.classList.contains("is-open")) {
        setDrawerState(false);
        navToggle.focus();
      }
    });

    document.addEventListener("click", (e) => {
      if (
        primaryNav.classList.contains("is-open") &&
        !primaryNav.contains(e.target) &&
        !navToggle.contains(e.target)
      ) {
        setDrawerState(false);
      }
    });
  }

  // Smooth page transition for internal relative .html links + bfcache restore
  const pageShell = document.querySelector(".page-shell");
  const prefersReduced =
    window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  window.addEventListener("pageshow", () => {
    if (pageShell) pageShell.classList.remove("is-leaving");
    setDrawerState(false);
  });

  if (pageShell && !prefersReduced) {
    document.querySelectorAll('a[href$=".html"]').forEach((link) => {
      link.addEventListener("click", (e) => {
        if (
          e.defaultPrevented ||
          e.metaKey ||
          e.ctrlKey ||
          e.shiftKey ||
          e.altKey ||
          link.target === "_blank"
        ) {
          return;
        }
        const href = link.getAttribute("href");
        if (!href || href.startsWith("http")) return;

        e.preventDefault();
        pageShell.classList.add("is-leaving");
        setTimeout(() => {
          window.location.href = href;
        }, 150);
      });
    });
  }

  // Global scroll progress indicator (reuses #reading-progress if present)
  let progressBar = document.getElementById("reading-progress");
  if (!progressBar) {
    progressBar = document.createElement("div");
    progressBar.className = "reading-progress";
    progressBar.setAttribute("aria-hidden", "true");
    document.body.appendChild(progressBar);
  }

  // Floating Back-to-Top button
  const backToTop = document.createElement("button");
  backToTop.type = "button";
  backToTop.className = "back-to-top";
  backToTop.setAttribute("aria-label", "Back to top");
  backToTop.innerHTML = `<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><polyline points="18 15 12 9 6 15" stroke-linecap="round" stroke-linejoin="round"/></svg>`;
  document.body.appendChild(backToTop);

  backToTop.addEventListener("click", () => {
    window.scrollTo({
      top: 0,
      behavior: prefersReduced ? "auto" : "smooth",
    });
  });

  // Reusable Share This Page button in footer
  const footerLinks = document.querySelector(".footer-links");
  if (footerLinks && !document.getElementById("share-page-btn")) {
    const shareBtn = document.createElement("button");
    shareBtn.type = "button";
    shareBtn.id = "share-page-btn";
    shareBtn.className = "btn btn-sm btn-secondary";
    shareBtn.style.padding = "0.25rem 0.65rem";
    shareBtn.style.fontSize = "0.8rem";
    shareBtn.textContent = "Share Page";
    shareBtn.setAttribute("aria-label", "Share this page");

    shareBtn.addEventListener("click", async () => {
      const shareUrl = window.location.href;
      const isHttp = /^https?:$/i.test(window.location.protocol);
      const shareData = {
        title: document.title,
        url: shareUrl,
      };

      const setFeedback = (msg) => {
        shareBtn.textContent = msg;
        setTimeout(() => { shareBtn.textContent = "Share Page"; }, 2000);
      };

      if (
        window.isSecureContext &&
        isHttp &&
        typeof navigator.share === "function" &&
        (typeof navigator.canShare !== "function" || navigator.canShare(shareData))
      ) {
        try {
          await navigator.share(shareData);
          return;
        } catch (err) {
          if (err && err.name === "AbortError") {
            return;
          }
        }
      }

      if (window.isSecureContext && navigator.clipboard && typeof navigator.clipboard.writeText === "function") {
        try {
          await navigator.clipboard.writeText(shareUrl);
          setFeedback("Link copied");
          return;
        } catch {
          setFeedback("Copy failed");
          return;
        }
      }

      setFeedback("Copy unavailable");
    });
    footerLinks.appendChild(shareBtn);
  }

  window.addEventListener(
    "scroll",
    () => {
      const docHeight = document.documentElement.scrollHeight - window.innerHeight;
      const pct = docHeight > 0 ? Math.min(100, (window.scrollY / docHeight) * 100) : 0;
      progressBar.style.width = `${pct}%`;
      backToTop.classList.toggle("is-visible", window.scrollY > 360);
    },
    { passive: true }
  );

  // Docs TOC active state
  const docSections = Array.from(document.querySelectorAll(".doc-section[id]"));
  const tocLinks = Array.from(document.querySelectorAll(".docs-toc a"));

  if ("IntersectionObserver" in window && docSections.length > 0 && tocLinks.length > 0) {
    const tocObserver = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            const id = entry.target.getAttribute("id");
            tocLinks.forEach((a) => {
              a.classList.toggle("is-active", a.getAttribute("href") === `#${id}`);
            });
          }
        });
      },
      { rootMargin: "-25% 0px -65% 0px" }
    );
    docSections.forEach((sec) => tocObserver.observe(sec));
  }
})();
