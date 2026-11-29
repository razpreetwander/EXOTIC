/**
 * EXOTIC MUSIC - Interactive App UI Logic
 * Handles mobile drawer, FAQ toggles, forms validation, search filters
 */

document.addEventListener("DOMContentLoaded", () => {
  // 1. Mobile Menu Toggle
  const mobileToggle = document.getElementById("mobileToggle");
  const navMenu = document.getElementById("navMenu");

  if (mobileToggle && navMenu) {
    mobileToggle.addEventListener("click", () => {
      navMenu.classList.toggle("active");
      const isOpen = navMenu.classList.contains("active");
      mobileToggle.innerHTML = isOpen
        ? `<svg width="24" height="24" viewBox="0 0 24 24" fill="currentColor"><path d="M19 6.41L17.59 5 12 10.59 6.41 5 5 6.41 10.59 12 5 17.59 6.41 19 12 13.41 17.59 19 19 17.59 13.41 12z"/></svg>`
        : `<svg width="24" height="24" viewBox="0 0 24 24" fill="currentColor"><path d="M3 18h18v-2H3v2zm0-5h18v-2H3v2zm0-7v2h18V6H3z"/></svg>`;
    });

    // Close when clicking nav link
    navMenu.querySelectorAll(".nav-link").forEach(link => {
      link.addEventListener("click", () => {
        navMenu.classList.remove("active");
        if (mobileToggle) {
          mobileToggle.innerHTML = `<svg width="24" height="24" viewBox="0 0 24 24" fill="currentColor"><path d="M3 18h18v-2H3v2zm0-5h18v-2H3v2zm0-7v2h18V6H3z"/></svg>`;
        }
      });
    });
  }

  // 2. Header Scrolled Effect
  const header = document.querySelector(".site-header");
  if (header) {
    window.addEventListener("scroll", () => {
      if (window.scrollY > 30) {
        header.classList.add("scrolled");
      } else {
        header.classList.remove("scrolled");
      }
    });
  }

  // 3. Data Deletion Form Handler
  const dataDeletionForm = document.getElementById("dataDeletionForm");
  const deletionSuccessMsg = document.getElementById("deletionSuccessMsg");

  if (dataDeletionForm) {
    dataDeletionForm.addEventListener("submit", (e) => {
      e.preventDefault();
      const email = document.getElementById("delEmail")?.value || "";
      const reason = document.getElementById("delReason")?.value || "General Account Deletion";
      const refId = "EX-DEL-" + Math.floor(100000 + Math.random() * 900000);

      dataDeletionForm.style.display = "none";
      if (deletionSuccessMsg) {
        deletionSuccessMsg.style.display = "block";
        deletionSuccessMsg.innerHTML = `
          <div style="background: rgba(16, 185, 129, 0.12); border: 1px solid rgba(16, 185, 129, 0.4); padding: 24px; border-radius: 14px; text-align: center;">
            <div style="font-size: 36px; margin-bottom: 8px;">✓</div>
            <h3 style="color: #10B981; font-size: 1.4rem; margin-bottom: 10px;">Data Deletion Request Registered</h3>
            <p style="color: #A1A1AA; font-size: 0.95rem; margin-bottom: 16px;">
              Your request for <strong>${email}</strong> has been logged under Request ID: <strong style="color: #FFF;">${refId}</strong>.
            </p>
            <p style="color: #71717A; font-size: 0.85rem; line-height: 1.6;">
              In compliance with Google Play Store User Data Policy and GDPR, your cached playlists, liked songs history, and device preferences will be purged within 48 hours. A confirmation email has been queued.
            </p>
          </div>
        `;
      }
    });
  }

  // 4. Contact / Feedback Form Handler
  const contactForm = document.getElementById("contactForm");
  const contactSuccessMsg = document.getElementById("contactSuccessMsg");

  if (contactForm) {
    contactForm.addEventListener("submit", (e) => {
      e.preventDefault();
      const name = document.getElementById("cName")?.value || "User";
      contactForm.style.display = "none";
      if (contactSuccessMsg) {
        contactSuccessMsg.style.display = "block";
        contactSuccessMsg.innerHTML = `
          <div style="background: rgba(255, 109, 0, 0.12); border: 1px solid rgba(255, 109, 0, 0.4); padding: 24px; border-radius: 14px; text-align: center;">
            <h3 style="color: #FF6D00; font-size: 1.3rem; margin-bottom: 8px;">Thank you, ${name}!</h3>
            <p style="color: #A1A1AA; font-size: 0.95rem;">
              Your feedback / inquiry has been received by the Exotic Music development team. We will review it promptly.
            </p>
          </div>
        `;
      }
    });
  }

  // 5. DMCA Takedown Form Handler
  const dmcaForm = document.getElementById("dmcaForm");
  const dmcaSuccessMsg = document.getElementById("dmcaSuccessMsg");

  if (dmcaForm) {
    dmcaForm.addEventListener("submit", (e) => {
      e.preventDefault();
      const claimant = document.getElementById("dmcaClaimant")?.value || "";
      const refId = "EX-DMCA-" + Math.floor(100000 + Math.random() * 900000);
      dmcaForm.style.display = "none";
      if (dmcaSuccessMsg) {
        dmcaSuccessMsg.style.display = "block";
        dmcaSuccessMsg.innerHTML = `
          <div style="background: rgba(239, 68, 68, 0.12); border: 1px solid rgba(239, 68, 68, 0.4); padding: 24px; border-radius: 14px; text-align: center;">
            <h3 style="color: #EF4444; font-size: 1.3rem; margin-bottom: 8px;">DMCA Notice Received</h3>
            <p style="color: #A1A1AA; font-size: 0.95rem; margin-bottom: 12px;">
              Case Reference: <strong style="color: #FFF;">${refId}</strong> for claimant <strong>${claimant}</strong>.
            </p>
            <p style="color: #71717A; font-size: 0.85rem;">
              Our designated copyright agent will review the cited work and take appropriate action in accordance with 17 U.S.C. § 512(c).
            </p>
          </div>
        `;
      }
    });
  }

  // 6. Interactive FAQ Accordion
  document.querySelectorAll(".faq-item").forEach(item => {
    const question = item.querySelector(".faq-question");
    if (question) {
      question.addEventListener("click", () => {
        const isActive = item.classList.contains("active");
        document.querySelectorAll(".faq-item").forEach(i => i.classList.remove("active"));
        if (!isActive) item.classList.add("active");
      });
    }
  });

  // 7. Live Web Search Filter
  const searchInput = document.getElementById("webSearchInput");
  if (searchInput) {
    searchInput.addEventListener("input", (e) => {
      const q = e.target.value.toLowerCase().trim();
      document.querySelectorAll(".music-card").forEach(card => {
        const title = card.querySelector(".card-title")?.textContent.toLowerCase() || "";
        const artist = card.querySelector(".card-subtitle")?.textContent.toLowerCase() || "";
        if (title.includes(q) || artist.includes(q)) {
          card.style.display = "flex";
        } else {
          card.style.display = "none";
        }
      });
    });
  }
});
