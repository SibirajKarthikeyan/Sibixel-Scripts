(() => {
  const REPO_OWNER = "sibixel-studio";
  const REPO_NAME = "Sibixel-Scripts";
  const RELEASES_PAGE = `https://github.com/${REPO_OWNER}/${REPO_NAME}/releases`;
  const CACHE_KEY = "sibixel_releases_cache_v1";

  function escapeHtml(str) {
    const div = document.createElement("div");
    div.textContent = str == null ? "" : String(str);
    return div.innerHTML;
  }

  function stripEmojis(str) {
    if (!str) return "";
    return String(str)
      .replace(/[\p{Extended_Pictographic}\uFE0E\uFE0F\u200D]/gu, "")
      .replace(/[ \t]{2,}/g, " ")
      .replace(/^ +/gm, (m) => m);
  }

  function formatInlineMarkdown(escapedText) {
    let out = escapedText;
    // Inline code
    out = out.replace(/`([^`]+)`/g, "<code>$1</code>");
    // Links [text](url) - allow only http/https
    out = out.replace(/\[([^\]]+)\]\((https?:\/\/[^\s)]+)\)/g, '<a href="$2" target="_blank" rel="noopener noreferrer">$1</a>');
    // Bold **text** or __text__
    out = out.replace(/\*\*([^*]+)\*\*/g, "<strong>$1</strong>");
    out = out.replace(/__([^_]+)__/g, "<strong>$1</strong>");
    // Italic *text* or _text_
    out = out.replace(/(^|[^*])\*([^*]+)\*(?!\*)/g, "$1<em>$2</em>");
    out = out.replace(/(^|[^_])_([^_]+)_(?!_)/g, "$1<em>$2</em>");
    return out;
  }

  function renderMarkdown(rawText) {
    const cleaned = stripEmojis(rawText || "No release description provided.").replace(/\r\n/g, "\n");
    const lines = cleaned.split("\n");
    const html = [];
    let inCodeBlock = false;
    let codeLines = [];
    let inUl = false;
    let inOl = false;

    const closeLists = () => {
      if (inUl) { html.push("</ul>"); inUl = false; }
      if (inOl) { html.push("</ol>"); inOl = false; }
    };

    for (const line of lines) {
      const trimmed = line.trim();

      if (trimmed.startsWith("```")) {
        closeLists();
        if (inCodeBlock) {
          html.push(`<pre><code>${escapeHtml(codeLines.join("\n"))}</code></pre>`);
          codeLines = [];
          inCodeBlock = false;
        } else {
          inCodeBlock = true;
        }
        continue;
      }

      if (inCodeBlock) {
        codeLines.push(line);
        continue;
      }

      if (!trimmed) {
        closeLists();
        continue;
      }

      if (/^[-*_]{3,}$/.test(trimmed)) {
        closeLists();
        html.push("<hr />");
        continue;
      }

      const headingMatch = trimmed.match(/^(#{1,4})\s+(.+)$/);
      if (headingMatch) {
        closeLists();
        const level = headingMatch[1].length;
        const content = formatInlineMarkdown(escapeHtml(headingMatch[2].trim()));
        html.push(`<h${level + 2}>${content}</h${level + 2}>`);
        continue;
      }

      if (trimmed.startsWith("> ")) {
        closeLists();
        const content = formatInlineMarkdown(escapeHtml(trimmed.slice(2).trim()));
        html.push(`<blockquote>${content}</blockquote>`);
        continue;
      }

      const ulMatch = trimmed.match(/^[-*+]\s+(.+)$/);
      if (ulMatch) {
        if (inOl) { html.push("</ol>"); inOl = false; }
        if (!inUl) { html.push("<ul>"); inUl = true; }
        html.push(`<li>${formatInlineMarkdown(escapeHtml(ulMatch[1]))}</li>`);
        continue;
      }

      const olMatch = trimmed.match(/^\d+\.\s+(.+)$/);
      if (olMatch) {
        if (inUl) { html.push("</ul>"); inUl = false; }
        if (!inOl) { html.push("<ol>"); inOl = true; }
        html.push(`<li>${formatInlineMarkdown(escapeHtml(olMatch[1]))}</li>`);
        continue;
      }

      closeLists();
      html.push(`<p>${formatInlineMarkdown(escapeHtml(trimmed))}</p>`);
    }

    if (inCodeBlock && codeLines.length > 0) {
      html.push(`<pre><code>${escapeHtml(codeLines.join("\n"))}</code></pre>`);
    }
    closeLists();

    return html.join("\n");
  }

  function formatDate(isoString) {
    if (!isoString) return "";
    const d = new Date(isoString);
    if (Number.isNaN(d.getTime())) return "";
    return d.toLocaleDateString("en-US", {
      year: "numeric",
      month: "short",
      day: "numeric",
    });
  }

  function findInstallerAsset(release) {
    if (!release || !Array.isArray(release.assets) || release.assets.length === 0) {
      return null;
    }
    return release.assets.find((a) => /\.exe$/i.test(a.name)) || release.assets[0];
  }

  async function fetchAllReleases(forceRefresh = false) {
    if (!forceRefresh) {
      try {
        const cached = sessionStorage.getItem(CACHE_KEY);
        if (cached) {
          const parsed = JSON.parse(cached);
          if (Array.isArray(parsed) && parsed.length > 0) {
            return parsed;
          }
        }
      } catch {
        // Ignore storage errors
      }
    }

    const allReleases = [];
    let page = 1;

    while (true) {
      const url = `https://api.github.com/repos/${REPO_OWNER}/${REPO_NAME}/releases?per_page=100&page=${page}`;
      const res = await fetch(url, {
        headers: { Accept: "application/vnd.github+json" },
      });

      if (!res.ok) {
        throw new Error(`GitHub API returned HTTP ${res.status}`);
      }

      const batch = await res.json();
      if (!Array.isArray(batch) || batch.length === 0) {
        break;
      }

      allReleases.push(...batch);
      if (batch.length < 100) {
        break;
      }
      page += 1;
    }

    const publicReleases = allReleases
      .filter((r) => !r.draft)
      .sort((a, b) => {
        const da = new Date(a.published_at || a.created_at || 0).getTime();
        const db = new Date(b.published_at || b.created_at || 0).getTime();
        return db - da;
      });

    try {
      sessionStorage.setItem(CACHE_KEY, JSON.stringify(publicReleases));
    } catch {
      // Ignore storage quota errors
    }

    return publicReleases;
  }

  function bindLatestRelease(releases) {
    const latest = releases.find((r) => !r.prerelease) || releases[0];
    if (!latest) return;

    const tag = latest.tag_name || latest.name || "Latest";
    const published = formatDate(latest.published_at);
    const asset = findInstallerAsset(latest);
    const downloadUrl = asset ? asset.browser_download_url : latest.html_url || RELEASES_PAGE;
    const releaseUrl = latest.html_url || RELEASES_PAGE;

    const heroVersion = document.getElementById("hero-version-text");
    const heroBtn = document.getElementById("hero-download-btn");
    const heroLabel = document.getElementById("hero-download-label");
    if (heroVersion) heroVersion.textContent = `Latest: ${tag}`;
    if (heroBtn) heroBtn.href = downloadUrl;
    if (heroLabel) heroLabel.textContent = `Download ${tag}`;

    const previewTag = document.getElementById("preview-release-tag");
    const previewDate = document.getElementById("preview-release-date");
    const previewBtn = document.getElementById("preview-release-btn");
    if (previewTag) previewTag.textContent = tag;
    if (previewDate && published) previewDate.textContent = `Released ${published}`;
    if (previewBtn) previewBtn.href = releaseUrl;

    const dlBadge = document.getElementById("download-version-badge");
    const dlDate = document.getElementById("download-release-date");
    const dlAsset = document.getElementById("download-asset-name");
    const dlBtn = document.getElementById("download-primary-btn");
    const dlBtnText = document.getElementById("download-btn-text");
    const dlNotes = document.getElementById("download-notes-link");

    if (dlBadge) dlBadge.textContent = `${tag} (Latest Stable)`;
    if (dlDate && published) dlDate.textContent = `Released ${published}`;
    if (dlAsset && asset) {
      const sizeMb = asset.size ? ` (${(asset.size / (1024 * 1024)).toFixed(1)} MB)` : "";
      dlAsset.innerHTML = `Installer: <code>${escapeHtml(asset.name)}</code>${escapeHtml(sizeMb)}`;
    }
    if (dlBtn) {
      dlBtn.href = downloadUrl;
      dlBtn.addEventListener("click", () => {
        if (dlBtnText) {
          const prev = dlBtnText.textContent;
          dlBtnText.textContent = "Starting download…";
          setTimeout(() => { dlBtnText.textContent = prev; }, 2200);
        }
      });
    }
    if (dlBtnText) dlBtnText.textContent = `Download ${tag} Installer`;
    if (dlNotes) dlNotes.href = releaseUrl;

    // Optional SHA-256 checksum from GitHub asset digest
    const checksumBox = document.getElementById("download-checksum-box");
    const checksumVal = document.getElementById("download-checksum-value");
    const copyChecksumBtn = document.getElementById("copy-checksum-btn");
    if (checksumBox && checksumVal && asset && typeof asset.digest === "string" && asset.digest.startsWith("sha256:")) {
      const sha = asset.digest.slice(7);
      checksumVal.textContent = sha;
      checksumBox.hidden = false;
      if (copyChecksumBtn && navigator.clipboard) {
        copyChecksumBtn.addEventListener("click", () => {
          navigator.clipboard.writeText(sha).then(() => {
            copyChecksumBtn.textContent = "Copied";
            setTimeout(() => { copyChecksumBtn.textContent = "Copy Checksum"; }, 1800);
          }).catch(() => {});
        });
      }
    }
  }

  function highlightMatch(escapedText, query) {
    if (!query) return escapedText;
    const safeQ = query.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    return escapedText.replace(new RegExp(`(${safeQ})`, "gi"), '<mark class="search-highlight">$1</mark>');
  }

  function initReleasesPage(allReleases) {
    const highlightEl = document.getElementById("latest-release-highlight");
    const listEl = document.getElementById("release-timeline");
    const countEl = document.getElementById("releases-count");
    const searchEl = document.getElementById("releases-search");
    const filterBtns = Array.from(document.querySelectorAll(".filter-btn[data-filter]"));

    if (!listEl) return;

    // Render Latest Stable Release Highlight
    const latestStable = allReleases.find((r) => !r.prerelease);
    if (highlightEl && latestStable) {
      const lTag = escapeHtml(latestStable.tag_name || "Latest");
      const lDate = escapeHtml(formatDate(latestStable.published_at || latestStable.created_at));
      const lAsset = findInstallerAsset(latestStable);
      const lSize = lAsset && lAsset.size ? ` (${(lAsset.size / (1024 * 1024)).toFixed(1)} MB)` : "";
      highlightEl.innerHTML = `
        <div class="latest-release-highlight">
          <div class="release-card-header" style="margin-bottom:0.5rem;">
            <div>
              <div class="release-title-row">
                <span class="badge badge-accent">Latest Stable Release</span>
                <span class="release-tag">${lTag}</span>
                ${lDate ? `<span class="release-date" style="margin-top:0;">${lDate}</span>` : ""}
              </div>
              ${lAsset ? `<div style="font-size:0.86rem; color:var(--text-secondary); margin-top:0.5rem;">Installer: <code>${escapeHtml(lAsset.name)}</code>${escapeHtml(lSize)}</div>` : ""}
            </div>
            <div class="release-actions">
              ${lAsset ? `<a href="${escapeHtml(lAsset.browser_download_url)}" class="btn btn-sm btn-primary" target="_blank" rel="noopener noreferrer">Download Installer</a>` : ""}
              <a href="#release-${lTag}" class="btn btn-sm btn-secondary">View Full Release Notes</a>
            </div>
          </div>
        </div>
      `;
      highlightEl.hidden = false;
    }

    // Version Comparison
    const toggleCompareBtn = document.getElementById("toggle-compare-btn");
    const comparePanel = document.getElementById("compare-panel");
    const compareCloseBtn = document.getElementById("compare-close-btn");
    const compareA = document.getElementById("compare-a");
    const compareB = document.getElementById("compare-b");
    const compareGrid = document.getElementById("compare-grid");

    function renderComparison() {
      if (!compareA || !compareB || !compareGrid) return;
      const relA = allReleases.find((r) => r.tag_name === compareA.value);
      const relB = allReleases.find((r) => r.tag_name === compareB.value);
      compareGrid.innerHTML = [relA, relB]
        .map((rel) => {
          if (!rel) return "";
          const tag = escapeHtml(rel.tag_name || "");
          const date = escapeHtml(formatDate(rel.published_at || rel.created_at));
          const type = rel.prerelease ? "Prerelease" : "Stable";
          return `
            <div class="panel" style="padding:1.25rem;">
              <div class="release-title-row" style="margin-bottom:0.5rem;">
                <span class="release-tag">${tag}</span>
                <span class="badge ${rel.prerelease ? "badge-warn" : "badge-accent"}">${type}</span>
              </div>
              ${date ? `<div class="release-date" style="margin-bottom:0.85rem;">Published ${date}</div>` : ""}
              <div class="release-body">${renderMarkdown(rel.body || "No release description provided.")}</div>
            </div>
          `;
        })
        .join("");
    }

    if (compareA && compareB && allReleases.length >= 2) {
      const optionsHtml = allReleases
        .map((r) => `<option value="${escapeHtml(r.tag_name)}">${escapeHtml(r.tag_name)}</option>`)
        .join("");
      compareA.innerHTML = optionsHtml;
      compareB.innerHTML = optionsHtml;
      compareA.selectedIndex = 1;
      compareB.selectedIndex = 0;
      compareA.addEventListener("change", renderComparison);
      compareB.addEventListener("change", renderComparison);
    }

    if (toggleCompareBtn && comparePanel) {
      toggleCompareBtn.addEventListener("click", () => {
        const isHidden = comparePanel.hidden;
        comparePanel.hidden = !isHidden;
        toggleCompareBtn.setAttribute("aria-expanded", String(isHidden));
        toggleCompareBtn.classList.toggle("is-active", isHidden);
        if (isHidden) renderComparison();
      });
    }

    if (compareCloseBtn && comparePanel && toggleCompareBtn) {
      compareCloseBtn.addEventListener("click", () => {
        comparePanel.hidden = true;
        toggleCompareBtn.setAttribute("aria-expanded", "false");
        toggleCompareBtn.classList.remove("is-active");
      });
    }

    let currentFilter = "all";
    let searchQuery = "";

    function render() {
      const q = searchQuery.trim().toLowerCase();
      const filtered = allReleases.filter((rel) => {
        if (currentFilter === "stable" && rel.prerelease) return false;
        if (currentFilter === "prerelease" && !rel.prerelease) return false;
        if (!q) return true;
        const hay = `${rel.tag_name || ""} ${rel.name || ""} ${rel.body || ""}`.toLowerCase();
        return hay.includes(q);
      });

      if (countEl) {
        countEl.textContent = `Showing ${filtered.length} of ${allReleases.length} public releases`;
      }

      if (filtered.length === 0) {
        listEl.innerHTML = `
          <div class="state-box">
            <p>No releases match your current search or filter.</p>
            <button type="button" class="btn btn-sm btn-secondary" id="reset-search-btn">Reset Search</button>
          </div>
        `;
        const resetBtn = document.getElementById("reset-search-btn");
        if (resetBtn) {
          resetBtn.addEventListener("click", () => {
            searchQuery = "";
            if (searchEl) searchEl.value = "";
            currentFilter = "all";
            filterBtns.forEach((b) => b.classList.toggle("is-active", b.dataset.filter === "all"));
            render();
          });
        }
        return;
      }

      listEl.innerHTML = filtered
        .map((rel, idx) => {
          const rawTag = rel.tag_name || "Release";
          const tag = escapeHtml(rawTag);
          const name = escapeHtml(rel.name && rel.name !== rel.tag_name ? stripEmojis(rel.name).trim() : "");
          const date = escapeHtml(formatDate(rel.published_at || rel.created_at));
          const rawBody = (rel.body || "No release description provided.").trim();
          const bodyHtml = renderMarkdown(rawBody);
          const asset = findInstallerAsset(rel);
          const assetSize = asset && asset.size ? ` (${(asset.size / (1024 * 1024)).toFixed(1)} MB)` : "";
          const releaseUrl = escapeHtml(rel.html_url || RELEASES_PAGE);
          const isLong = rawBody.length > 320 || rawBody.split("\n").length > 6;

          const latestBadge = idx === 0 && currentFilter === "all" && !q
            ? `<span class="badge badge-accent">Latest</span>`
            : "";
          const preBadge = rel.prerelease
            ? `<span class="badge badge-warn">Prerelease</span>`
            : "";

          return `
            <article class="release-card" id="release-${tag}">
              <div class="release-card-header">
                <div>
                  <div class="release-title-row">
                    <span class="release-tag">${highlightMatch(tag, searchQuery.trim())}</span>
                    ${name ? `<span class="release-name">${highlightMatch(name, searchQuery.trim())}</span>` : ""}
                    ${latestBadge}
                    ${preBadge}
                  </div>
                  ${date ? `<div class="release-date">Published ${date}${asset ? ` · <code>${escapeHtml(asset.name)}</code>${escapeHtml(assetSize)}` : ""}</div>` : ""}
                </div>
                <div class="release-actions">
                  ${
                    asset
                      ? `<a href="${escapeHtml(asset.browser_download_url)}" class="btn btn-sm btn-primary" target="_blank" rel="noopener noreferrer">Download</a>`
                      : ""
                  }
                  <button type="button" class="btn btn-sm btn-secondary copy-link-btn" data-tag="${tag}">Copy Link</button>
                  <a href="${releaseUrl}" class="btn btn-sm btn-secondary" target="_blank" rel="noopener noreferrer">GitHub</a>
                </div>
              </div>
              <div class="release-body ${isLong ? "is-collapsed" : ""}">${bodyHtml}</div>
              ${
                isLong
                  ? `<button type="button" class="release-toggle-btn" aria-expanded="false">Show full release notes</button>`
                  : ""
              }
            </article>
          `;
        })
        .join("");

      listEl.querySelectorAll(".release-toggle-btn").forEach((btn) => {
        btn.addEventListener("click", () => {
          const bodyEl = btn.previousElementSibling;
          const expanded = btn.getAttribute("aria-expanded") === "true";
          btn.setAttribute("aria-expanded", String(!expanded));
          bodyEl.classList.toggle("is-collapsed", expanded);
          btn.textContent = expanded ? "Show full release notes" : "Collapse release notes";
        });
      });

      listEl.querySelectorAll(".copy-link-btn").forEach((btn) => {
        btn.addEventListener("click", () => {
          const tag = btn.dataset.tag;
          const shareUrl = `${window.location.origin}${window.location.pathname}#release-${encodeURIComponent(tag)}`;
          if (navigator.clipboard) {
            navigator.clipboard.writeText(shareUrl).then(() => {
              btn.textContent = "Copied";
              setTimeout(() => { btn.textContent = "Copy Link"; }, 1800);
            }).catch(() => {});
          }
        });
      });
    }

    if (searchEl) {
      searchEl.addEventListener("input", (e) => {
        searchQuery = e.target.value;
        render();
      });
    }

    filterBtns.forEach((btn) => {
      btn.addEventListener("click", () => {
        filterBtns.forEach((b) => b.classList.remove("is-active"));
        btn.classList.add("is-active");
        currentFilter = btn.dataset.filter || "all";
        render();
      });
    });

    render();

    // Auto-scroll & expand if URL hash targets a specific release
    if (window.location.hash && window.location.hash.startsWith("#release-")) {
      const targetEl = document.getElementById(window.location.hash.slice(1));
      if (targetEl) {
        const toggleBtn = targetEl.querySelector(".release-toggle-btn");
        if (toggleBtn && toggleBtn.getAttribute("aria-expanded") === "false") {
          toggleBtn.click();
        }
        setTimeout(() => targetEl.scrollIntoView({ behavior: "smooth", block: "start" }), 120);
      }
    }
  }

  function renderReleasesError(err) {
    const listEl = document.getElementById("release-timeline");
    const countEl = document.getElementById("releases-count");
    if (countEl) countEl.textContent = "Unable to load release history.";
    if (!listEl) return;

    listEl.innerHTML = `
      <div class="state-box">
        <p>Could not fetch releases from GitHub (${escapeHtml(err.message || "Network error")}).</p>
        <div class="download-actions" style="justify-content:center; margin-bottom:0;">
          <button type="button" class="btn btn-primary" id="releases-retry-btn">Retry</button>
          <a href="${RELEASES_PAGE}" class="btn btn-secondary" target="_blank" rel="noopener noreferrer">Open GitHub Releases</a>
        </div>
      </div>
    `;

    const retryBtn = document.getElementById("releases-retry-btn");
    if (retryBtn) {
      retryBtn.addEventListener("click", () => load(true));
    }
  }

  async function load(forceRefresh = false) {
    const listEl = document.getElementById("release-timeline");
    if (listEl && forceRefresh) {
      listEl.innerHTML = `<div class="state-box">Loading complete release history from GitHub…</div>`;
    }

    try {
      const releases = await fetchAllReleases(forceRefresh);
      bindLatestRelease(releases);
      initReleasesPage(releases);
    } catch (err) {
      renderReleasesError(err);
    }
  }

  load(false);
})();
