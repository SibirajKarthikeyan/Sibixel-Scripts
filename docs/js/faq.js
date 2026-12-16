(() => {
  const FAQ_ITEMS = [
    {
      cat: "general",
      q: "What is Sibixel Scripts?",
      a: "Sibixel Scripts is a desktop utility suite developed by Sibixel Studio for Microsoft Windows. It brings together built-in system maintenance, cache cleanup, and configuration scripts inside a modern, responsive interface."
    },
    {
      cat: "general",
      q: "What does Sibixel Scripts do?",
      a: "It lets you safely clean temporary files, clear GPU and DirectX shader caches, reset Windows Update and Delivery Optimization caches, manage application-specific caches (creative, 3D, browser, and developer tools), and apply selected Windows configurations."
    },
    {
      cat: "general",
      q: "Is Sibixel Scripts free or proprietary software?",
      a: "Sibixel Scripts is proprietary software owned by Sibixel Studio. Users are granted a limited license to download, install, and use it for personal or internal commercial use under the terms of the Sibixel Studio Proprietary Software License."
    },
    {
      cat: "installation",
      q: "Which Windows versions are supported?",
      a: "Sibixel Scripts supports Microsoft Windows 10 and Windows 11 (64-bit)."
    },
    {
      cat: "installation",
      q: "Is administrator permission required?",
      a: "Yes, administrator privileges (UAC elevation) are required for system service, Windows Update, and registry maintenance utilities."
    },
    {
      cat: "installation",
      q: "How do I install Sibixel Scripts?",
      a: "Download Sibixel Scripts Setup.exe from the Download page, run the installer, accept the Sibixel Studio Proprietary Software License, choose your installation directory, and launch the app."
    },
    {
      cat: "installation",
      q: "Where can I download the latest version?",
      a: "You can download the latest stable installer directly from the Download page or browse all public releases on the Releases page."
    },
    {
      cat: "features",
      q: "Can I create custom scripts?",
      a: "Yes. Sibixel Scripts includes Custom Scripts support with a built-in Script Editor so you can create, edit, and run your own maintenance scripts alongside the built-in utilities."
    },
    {
      cat: "features",
      q: "Does Sibixel Scripts support both CMD and PowerShell scripts?",
      a: "Yes. Custom Scripts support both Windows Command (.bat/.cmd) and PowerShell (.ps1) scripts."
    },
    {
      cat: "features",
      q: "What are Presets and Favorites?",
      a: "Execution Presets let you group multiple utilities into reusable workflows, while Favorites let you star any built-in or custom script for quick one-click access."
    },
    {
      cat: "features",
      q: "Can I execute multiple scripts sequentially?",
      a: "Yes. You can queue multiple utilities together or run an Execution Preset to execute them sequentially with live progress tracking in the Report Console."
    },
    {
      cat: "updates",
      q: "How does Auto Update work?",
      a: "Sibixel Scripts includes built-in Auto Update support that checks for new official releases, downloads the update, and launches the installer."
    },
    {
      cat: "updates",
      q: "How can I check the latest version?",
      a: "The Download page and Releases page dynamically display the latest stable version fetched from the official GitHub Releases API."
    },
    {
      cat: "updates",
      q: "Where can I find previous releases?",
      a: "All public releases—including older versions and prereleases—are listed on the Releases page."
    },
    {
      cat: "settings",
      q: "Where is user data stored?",
      a: "User data, settings, presets, and custom scripts are stored in your Windows Documents folder for straightforward backup and portability."
    },
    {
      cat: "settings",
      q: "How do I completely uninstall Sibixel Scripts?",
      a: "Run the Sibixel Scripts uninstaller from Windows Settings or Control Panel and choose Complete Uninstall to remove all application files and preferences."
    },
    {
      cat: "settings",
      q: "Can I keep my preferences when uninstalling?",
      a: "Yes. The uninstaller provides a Keep User Preferences option if you want to preserve your settings, presets, and custom scripts."
    },
    {
      cat: "troubleshooting",
      q: "What should I do if a script fails?",
      a: "Check the live Report Console output for details. If a system service or protected folder failed due to permissions, ensure Sibixel Scripts is running with Administrator privileges (UAC)."
    },
    {
      cat: "troubleshooting",
      q: "Where can I report bugs or suggest a feature?",
      a: "Use the Feedback & Bug Reporting options below on this page to open an issue on the official sibixel-studio/Sibixel-Scripts GitHub repository."
    }
  ];

  const listEl = document.getElementById("faq-list");
  const countEl = document.getElementById("faq-count");
  const searchEl = document.getElementById("faq-search");
  const catBtns = Array.from(document.querySelectorAll(".filter-btn[data-faq-cat]"));

  if (!listEl) return;

  let activeCat = "all";
  let query = "";

  function escapeHtml(str) {
    const div = document.createElement("div");
    div.textContent = str;
    return div.innerHTML;
  }

  function highlight(text, q) {
    const escaped = escapeHtml(text);
    if (!q) return escaped;
    const safeQ = q.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    return escaped.replace(new RegExp(`(${safeQ})`, "gi"), '<mark class="search-highlight">$1</mark>');
  }

  function render() {
    const q = query.trim().toLowerCase();
    const filtered = FAQ_ITEMS.filter((item) => {
      if (activeCat !== "all" && item.cat !== activeCat) return false;
      if (!q) return true;
      return item.q.toLowerCase().includes(q) || item.a.toLowerCase().includes(q);
    });

    if (countEl) {
      countEl.textContent = `Showing ${filtered.length} of ${FAQ_ITEMS.length} questions`;
    }

    if (filtered.length === 0) {
      listEl.innerHTML = `
        <div class="state-box">
          <p>No FAQ entries match your current search or category.</p>
          <button type="button" class="btn btn-sm btn-secondary" id="faq-reset-btn">Reset Search</button>
        </div>
      `;
      const resetBtn = document.getElementById("faq-reset-btn");
      if (resetBtn) {
        resetBtn.addEventListener("click", () => {
          query = "";
          if (searchEl) searchEl.value = "";
          activeCat = "all";
          catBtns.forEach((b) => b.classList.toggle("is-active", b.dataset.faqCat === "all"));
          render();
        });
      }
      return;
    }

    listEl.innerHTML = filtered
      .map((item, idx) => {
        const ansId = `faq-ans-${idx}`;
        return `
          <div class="faq-item">
            <button type="button" class="faq-trigger" aria-expanded="false" aria-controls="${ansId}">
              <span>${highlight(item.q, query.trim())}</span>
              <svg class="faq-chevron" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                <polyline points="6 9 12 15 18 9" stroke-linecap="round" stroke-linejoin="round"/>
              </svg>
            </button>
            <div class="faq-answer" id="${ansId}" hidden>
              ${highlight(item.a, query.trim())}
            </div>
          </div>
        `;
      })
      .join("");

    listEl.querySelectorAll(".faq-trigger").forEach((btn) => {
      btn.addEventListener("click", () => {
        const expanded = btn.getAttribute("aria-expanded") === "true";
        const ans = document.getElementById(btn.getAttribute("aria-controls"));
        btn.setAttribute("aria-expanded", String(!expanded));
        if (ans) ans.hidden = expanded;
      });
    });
  }

  if (searchEl) {
    searchEl.addEventListener("input", (e) => {
      query = e.target.value;
      render();
    });
  }

  catBtns.forEach((btn) => {
    btn.addEventListener("click", () => {
      catBtns.forEach((b) => b.classList.remove("is-active"));
      btn.classList.add("is-active");
      activeCat = btn.dataset.faqCat || "all";
      render();
    });
  });

  render();
})();
