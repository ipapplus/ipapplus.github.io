(() => {
  const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
  if (reduced) return;

  const glow = document.createElement('div');
  glow.className = 'cursor-glow';
  document.body.appendChild(glow);
  addEventListener('pointermove', (e) => {
    glow.style.opacity = '1';
    glow.style.left = e.clientX + 'px';
    glow.style.top = e.clientY + 'px';
  }, { passive: true });

  const card = document.querySelector('.profile');
  if (card && matchMedia('(pointer: fine)').matches) {
    card.addEventListener('pointermove', (e) => {
      const r = card.getBoundingClientRect();
      const x = (e.clientX - r.left) / r.width - 0.5;
      const y = (e.clientY - r.top) / r.height - 0.5;
      card.style.transform = `perspective(900px) rotateY(${x * 5}deg) rotateX(${-y * 5}deg)`;
    });
    card.addEventListener('pointerleave', () => {
      card.style.transition = 'transform .5s cubic-bezier(.22,1,.36,1)';
      card.style.transform = '';
      setTimeout(() => { card.style.transition = ''; }, 520);
    });
  }

  const io = new IntersectionObserver((entries) => {
    entries.forEach((en, i) => {
      if (!en.isIntersecting) return;
      en.target.style.transitionDelay = Math.min(i * 45, 270) + 'ms';
      en.target.classList.add('in-view');
      io.unobserve(en.target);
      setTimeout(() => { en.target.style.transitionDelay = ''; }, 800);
    });
  }, { threshold: 0.08 });

  const watch = (root) => root.querySelectorAll('.package-entry:not(.in-view)').forEach((el) => io.observe(el));
  watch(document);
  new MutationObserver(() => watch(document)).observe(document.body, { childList: true, subtree: true });
})();
