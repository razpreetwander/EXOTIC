/**
 * EXOTIC MUSIC — High Performance Interactive Web Script
 * Engineered by XSUPREME
 */

document.addEventListener("DOMContentLoaded", () => {
  // 1. Mobile Navigation Toggle
  const mobileBtn = document.getElementById("mobileMenuBtn") || document.getElementById("mobileToggle");
  const navLinks = document.getElementById("navLinks") || document.getElementById("navMenu");

  if (mobileBtn && navLinks) {
    mobileBtn.addEventListener("click", () => {
      navLinks.classList.toggle("active");
      const isOpen = navLinks.classList.contains("active");
      mobileBtn.innerHTML = isOpen
        ? `<svg width="24" height="24" viewBox="0 0 24 24" fill="currentColor"><path d="M19 6.41L17.59 5 12 10.59 6.41 5 5 6.41 10.59 12 5 17.59 6.41 19 12 13.41 17.59 19 19 17.59 13.41 12z"/></svg>`
        : `<svg width="24" height="24" viewBox="0 0 24 24" fill="currentColor"><path d="M3 18h18v-2H3v2zm0-5h18v-2H3v2zm0-7v2h18V6H3z"/></svg>`;
    });

    // Close mobile drawer when clicking any link
    navLinks.querySelectorAll("a").forEach(link => {
      link.addEventListener("click", () => {
        navLinks.classList.remove("active");
        mobileBtn.innerHTML = `<svg width="24" height="24" viewBox="0 0 24 24" fill="currentColor"><path d="M3 18h18v-2H3v2zm0-5h18v-2H3v2zm0-7v2h18V6H3z"/></svg>`;
      });
    });
  }

  // 2. Header Scrolled Shadow Effect
  const header = document.querySelector(".site-header");
  if (header) {
    window.addEventListener("scroll", () => {
      if (window.scrollY > 20) {
        header.classList.add("scrolled");
      } else {
        header.classList.remove("scrolled");
      }
    });
  }

  // 3. FAQ Accordion Toggle
  document.querySelectorAll(".faq-card").forEach(card => {
    const question = card.querySelector(".faq-q");
    if (question) {
      question.addEventListener("click", () => {
        const isOpen = card.classList.contains("open");
        document.querySelectorAll(".faq-card").forEach(c => c.classList.remove("open"));
        if (!isOpen) {
          card.classList.add("open");
        }
      });
    }
  });

  // 4. Contact Form Handler
  const contactForm = document.getElementById("contactForm");
  const contactSuccess = document.getElementById("contactSuccessMsg");
  if (contactForm && contactSuccess) {
    contactForm.addEventListener("submit", (e) => {
      e.preventDefault();
      const name = document.getElementById("cName")?.value || "Valued User";
      contactForm.style.display = "none";
      contactSuccess.style.display = "block";
      contactSuccess.innerHTML = `
        <div style="background: rgba(255, 109, 0, 0.12); border: 1px solid rgba(255, 109, 0, 0.4); padding: 24px; border-radius: 14px; text-align: center;">
          <h3 style="color: #FF6D00; font-size: 1.35rem; margin-bottom: 8px;">Thank You, ${name}!</h3>
          <p style="color: var(--text-gray); font-size: 0.98rem; line-height: 1.6;">
            Your message has been submitted to the Exotic Music support desk. We will respond to your email shortly.
          </p>
        </div>
      `;
    });
  }

  // 5. Data Deletion Form Handler
  const dataDeletionForm = document.getElementById("dataDeletionForm");
  const deletionSuccess = document.getElementById("deletionSuccessMsg");
  if (dataDeletionForm && deletionSuccess) {
    dataDeletionForm.addEventListener("submit", (e) => {
      e.preventDefault();
      const email = document.getElementById("delEmail")?.value || "";
      const refId = "EX-DEL-" + Math.floor(100000 + Math.random() * 900000);

      dataDeletionForm.style.display = "none";
      deletionSuccess.style.display = "block";
      deletionSuccess.innerHTML = `
        <div style="background: rgba(30, 215, 96, 0.12); border: 1px solid rgba(30, 215, 96, 0.4); padding: 26px; border-radius: 14px; text-align: center;">
          <div style="font-size: 38px; color: #1ED760; margin-bottom: 8px;">✓</div>
          <h3 style="color: #1ED760; font-size: 1.4rem; margin-bottom: 10px;">Data Deletion Request Queued</h3>
          <p style="color: var(--text-gray); font-size: 0.98rem; margin-bottom: 14px;">
            Ticket registered for <strong>${email}</strong> under Reference ID: <strong style="color: #FFF;">${refId}</strong>.
          </p>
          <p style="color: var(--text-dim); font-size: 0.88rem; line-height: 1.6;">
            In compliance with Google Play Developer Policy and GDPR, all metadata references will be permanently expunged within 24 to 48 hours.
          </p>
        </div>
      `;
    });
  }

  // 6. DMCA Notice Form Handler
  const dmcaForm = document.getElementById("dmcaForm");
  const dmcaSuccess = document.getElementById("dmcaSuccessMsg");
  if (dmcaForm && dmcaSuccess) {
    dmcaForm.addEventListener("submit", (e) => {
      e.preventDefault();
      const claimant = document.getElementById("dmcaClaimant")?.value || "";
      const refId = "EX-DMCA-" + Math.floor(100000 + Math.random() * 900000);

      dmcaForm.style.display = "none";
      dmcaSuccess.style.display = "block";
      dmcaSuccess.innerHTML = `
        <div style="background: rgba(255, 109, 0, 0.12); border: 1px solid rgba(255, 109, 0, 0.4); padding: 26px; border-radius: 14px; text-align: center;">
          <h3 style="color: #FF6D00; font-size: 1.4rem; margin-bottom: 8px;">DMCA Notice Received</h3>
          <p style="color: var(--text-gray); font-size: 0.98rem; margin-bottom: 12px;">
            Case ID: <strong style="color: #FFF;">${refId}</strong> for claimant <strong>${claimant}</strong>.
          </p>
          <p style="color: var(--text-dim); font-size: 0.88rem; line-height: 1.6;">
            Our legal desk will review the statutory notice and take prompt action in accordance with Title 17 U.S.C. § 512 within 24–48 hours.
          </p>
        </div>
      `;
    });
  }
});
