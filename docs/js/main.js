(() => {
  // Reliable continuous hero phrase rotator
  const rotatorEl = document.getElementById("hero-rotator");
  const prefersReduced =
    window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  if (rotatorEl && !prefersReduced) {
    const phrases = [
      'Smarter <span class="text-gradient">System</span> Maintenance.',
      'Powerful <span class="text-gradient">Cleanup</span> Tools.',
      'Complete <span class="text-gradient">System</span> Control.',
      'Simplify Your <span class="text-gradient">Workflow.</span>',
    ];
    let idx = 0;

    const cyclePhrase = () => {
      rotatorEl.classList.add("is-exiting");

      window.setTimeout(() => {
        idx = (idx + 1) % phrases.length;
        rotatorEl.classList.add("no-transition");
        rotatorEl.classList.remove("is-exiting");
        rotatorEl.classList.add("is-entering");
        rotatorEl.innerHTML = phrases[idx];

        // Force reflow so the entering state is committed before transitioning
        void rotatorEl.offsetWidth;

        rotatorEl.classList.remove("no-transition");
        rotatorEl.classList.remove("is-entering");
      }, 360);
    };

    window.setInterval(cyclePhrase, 3400);
  }

  // Subtle stagger on panels and doc sections
  document.querySelectorAll(".features-bento .panel.reveal, .bento-stack .panel.reveal, .doc-section.reveal").forEach((el, index) => {
    el.style.transitionDelay = `${Math.min(index * 45, 270)}ms`;
  });

  // Scroll reveal via IntersectionObserver
  const revealEls = document.querySelectorAll(".reveal");
  if ("IntersectionObserver" in window && revealEls.length > 0) {
    const observer = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add("is-visible");
            observer.unobserve(entry.target);
          }
        });
      },
      { threshold: 0.1 }
    );
    revealEls.forEach((el) => observer.observe(el));
  } else {
    revealEls.forEach((el) => el.classList.add("is-visible"));
  }
})();
