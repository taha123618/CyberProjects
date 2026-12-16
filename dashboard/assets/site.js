(function () {
  "use strict";

  var REPO_URL = "https://github.com/taha123618/CyberProjects";
  var STORAGE_KEY = "cyberprojects_lab_progress_v1";

  var NAV_ITEMS = [
    { href: "index.html", label: "Overview" },
    { href: "catalog.html", label: "Lab Catalog" },
    { href: "architecture.html", label: "Architecture & DevSecOps" },
    { href: "mitre.html", label: "MITRE ATT&CK" },
    { href: "tracks.html", label: "Purple-Team & Capstone" },
    { href: "ports.html", label: "Ports & Sizing" }
  ];

  function currentFile() {
    var path = window.location.pathname || "";
    var file = path.split("/").pop() || "index.html";
    if (file === "" || file === "dashboard") return "index.html";
    return file;
  }

  function renderHeader() {
    var header = document.getElementById("site-header");
    if (!header) return;
    var activeFile = currentFile();
    if (activeFile === "lab.html") activeFile = "catalog.html";

    var linksHtml = NAV_ITEMS.map(function (item) {
      var cls = item.href === activeFile ? ' class="active"' : "";
      return '<a href="' + item.href + '"' + cls + ">" + item.label + "</a>";
    }).join("");

    header.innerHTML =
      '<div class="nav-inner">' +
        '<a class="brand" href="index.html">' +
          '<span class="brand-mark">CP</span>' +
          '<span>CyberProjects Platform</span>' +
        "</a>" +
        '<button class="nav-toggle" type="button" aria-label="Toggle navigation" id="nav-toggle">Menu</button>' +
        '<nav class="nav-links" id="nav-links" aria-label="Primary navigation">' +
          linksHtml +
          '<a class="nav-cta" href="' + REPO_URL + '" target="_blank" rel="noopener">GitHub Repo &rarr;</a>' +
        "</nav>" +
      "</div>";

    var toggle = document.getElementById("nav-toggle");
    var links = document.getElementById("nav-links");
    if (toggle && links) {
      toggle.addEventListener("click", function () {
        links.classList.toggle("open");
      });
    }
  }

  function renderFooter() {
    var footer = document.getElementById("site-footer");
    if (!footer) return;
    footer.innerHTML =
      '<div class="footer-inner">' +
        '<div><strong>CyberProjects</strong> — Isolated SOC, DFIR, Threat Hunting &amp; Penetration Testing Engineering Platform (Authorized Lab Use Only).</div>' +
        '<div>' +
          '<a href="index.html">Overview</a> &middot; ' +
          '<a href="catalog.html">29 Labs</a> &middot; ' +
          '<a href="architecture.html">Threat Model</a> &middot; ' +
          '<a href="mitre.html">MITRE ATT&amp;CK</a> &middot; ' +
          '<a href="' + REPO_URL + '" target="_blank" rel="noopener">GitHub Source</a>' +
        "</div>" +
      "</div>";
  }

  function wireCopyButtons(root) {
    var scope = root || document;
    var buttons = scope.querySelectorAll("[data-copy]");
    Array.prototype.forEach.call(buttons, function (btn) {
      if (btn.dataset.copyWired) return;
      btn.dataset.copyWired = "1";
      btn.addEventListener("click", function () {
        var text = btn.getAttribute("data-copy") || "";
        if (!text) {
          var block = btn.closest(".code-block");
          var pre = block ? block.querySelector("pre") : null;
          text = pre ? pre.textContent.trim() : "";
        }
        if (navigator.clipboard && navigator.clipboard.writeText) {
          navigator.clipboard.writeText(text).then(function () {
            var orig = btn.textContent;
            btn.textContent = "Copied!";
            setTimeout(function () { btn.textContent = orig; }, 1400);
          });
        }
      });
    });
  }

  function getProgress() {
    try {
      return JSON.parse(localStorage.getItem(STORAGE_KEY) || "{}") || {};
    } catch (e) {
      return {};
    }
  }

  function saveProgress(state) {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch (e) {}
  }

  function escapeHtml(str) {
    return String(str || "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
  }

  function codeBlockHtml(title, code) {
    return (
      '<div class="code-block">' +
        '<div class="code-block-head">' +
          "<span>" + escapeHtml(title) + "</span>" +
          '<button class="copy-btn" type="button" data-copy="' + escapeHtml(code) + '">Copy</button>' +
        "</div>" +
        "<pre><code>" + escapeHtml(code) + "</code></pre>" +
      "</div>"
    );
  }

  window.CyberSite = {
    REPO_URL: REPO_URL,
    STORAGE_KEY: STORAGE_KEY,
    getProgress: getProgress,
    saveProgress: saveProgress,
    escapeHtml: escapeHtml,
    codeBlockHtml: codeBlockHtml,
    wireCopyButtons: wireCopyButtons
  };

  document.addEventListener("DOMContentLoaded", function () {
    renderHeader();
    renderFooter();
    wireCopyButtons(document);
  });
})();
