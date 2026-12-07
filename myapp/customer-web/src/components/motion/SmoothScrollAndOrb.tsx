import { useEffect, useState } from 'react';
import { ArrowUp } from 'lucide-react';
import { useCart } from '../../context/CartContext';
import { useStore } from '../../context/StoreContext';

/**
 * Provides desktop inertial smooth wheel scrolling (respecting nested scrollable
 * containers and prefers-reduced-motion) plus a floating circular scroll-progress
 * Back-To-Top orb.
 */
export function SmoothScrollAndOrb() {
  const { isCartOpen } = useCart();
  const { activeDishId } = useStore();
  const [showOrb, setShowOrb] = useState(false);
  const [pct, setPct] = useState(0);

  // Track scroll progress for floating orb
  useEffect(() => {
    let rafId: number | null = null;
    const onScroll = () => {
      if (rafId != null) return;
      rafId = window.requestAnimationFrame(() => {
        rafId = null;
        const y = window.scrollY;
        const max = Math.max(1, document.documentElement.scrollHeight - window.innerHeight);
        setShowOrb(y > 520);
        setPct(Math.min(100, Math.max(0, Math.round((y / max) * 100))));
      });
    };
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => {
      if (rafId != null) window.cancelAnimationFrame(rafId);
      window.removeEventListener('scroll', onScroll);
    };
  }, []);

  // Desktop inertial smooth wheel damper
  useEffect(() => {
    const isDesktopFine = window.matchMedia('(hover: hover) and (pointer: fine)').matches;
    const isReduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (!isDesktopFine || isReduced) return;

    let targetY = window.scrollY;
    let currentY = window.scrollY;
    let ticking = false;
    let rafId = 0;

    const hasScrollableParent = (el: HTMLElement | null): boolean => {
      let node = el;
      while (node && node !== document.body && node !== document.documentElement) {
        const style = window.getComputedStyle(node);
        const overflowY = style.overflowY;
        if (
          (overflowY === 'auto' || overflowY === 'scroll') &&
          node.scrollHeight > node.clientHeight + 2
        ) {
          return true;
        }
        node = node.parentElement;
      }
      return false;
    };

    const animate = () => {
      const diff = targetY - currentY;
      if (Math.abs(diff) < 0.6) {
        currentY = targetY;
        window.scrollTo(0, currentY);
        ticking = false;
        return;
      }
      currentY += diff * 0.14;
      window.scrollTo(0, currentY);
      rafId = window.requestAnimationFrame(animate);
    };

    const onWheel = (e: WheelEvent) => {
      if (e.ctrlKey || e.metaKey) return;
      if (document.body.style.overflow === 'hidden') return;
      if (hasScrollableParent(e.target as HTMLElement | null)) return;
      // Only apply gentle inertial smoothing to discrete wheel ticks; let native trackpad momentum flow naturally
      if (Math.abs(e.deltaY) < 45) {
        targetY = window.scrollY;
        currentY = window.scrollY;
        return;
      }
      e.preventDefault();
      if (!ticking) {
        currentY = window.scrollY;
        targetY = window.scrollY;
      }
      const maxScroll = Math.max(
        0,
        document.documentElement.scrollHeight - window.innerHeight
      );
      targetY = Math.max(0, Math.min(maxScroll, targetY + e.deltaY * 0.92));
      if (!ticking) {
        ticking = true;
        rafId = window.requestAnimationFrame(animate);
      }
    };

    const syncOnNativeScroll = () => {
      if (!ticking) {
        currentY = window.scrollY;
        targetY = window.scrollY;
      }
    };

    window.addEventListener('wheel', onWheel, { passive: false });
    window.addEventListener('scroll', syncOnNativeScroll, { passive: true });
    return () => {
      window.cancelAnimationFrame(rafId);
      window.removeEventListener('wheel', onWheel);
      window.removeEventListener('scroll', syncOnNativeScroll);
    };
  }, []);

  const radius = 19;
  const circumference = 2 * Math.PI * radius;
  const strokeOffset = circumference - (pct / 100) * circumference;

  const drawerOpen = isCartOpen || activeDishId != null;

  return (
    <button
      type="button"
      aria-label="Cuộn lên đầu trang"
      onClick={() => window.scrollTo({ top: 0, behavior: 'smooth' })}
      className={`scroll-top-orb ${showOrb && !drawerOpen ? 'is-visible' : ''}`}
    >
      <svg width="46" height="46" viewBox="0 0 46 46" aria-hidden="true">
        <circle
          cx="23"
          cy="23"
          r={radius}
          fill="rgba(16, 13, 12, 0.88)"
          stroke="rgba(200, 164, 107, 0.2)"
          strokeWidth="1.5"
        />
        <circle
          cx="23"
          cy="23"
          r={radius}
          fill="none"
          stroke="var(--gold-400)"
          strokeWidth="1.8"
          strokeDasharray={circumference}
          strokeDashoffset={strokeOffset}
          strokeLinecap="round"
          transform="rotate(-90 23 23)"
        />
      </svg>
      <span className="scroll-top-orb__icon">
        <ArrowUp size={16} />
      </span>

      <style>{`
        .scroll-top-orb {
          position: fixed;
          right: clamp(1rem, 2.5vw, 2rem);
          bottom: clamp(1.8rem, 3vw, 2.2rem);
          width: 46px;
          height: 46px;
          z-index: 860;
          display: grid;
          place-items: center;
          opacity: 0;
          pointer-events: none;
          transform: translate3d(0, 14px, 0) scale(0.9);
          transition: opacity 0.35s ease, transform 0.35s var(--ease-luxury);
        }
        .scroll-top-orb.is-visible {
          opacity: 1;
          pointer-events: auto;
          transform: translate3d(0, 0, 0) scale(1);
        }
        .scroll-top-orb:hover {
          transform: translate3d(0, -3px, 0) scale(1.06);
        }
        .scroll-top-orb__icon {
          position: absolute;
          color: var(--gold-300);
          display: grid;
          place-items: center;
        }
      `}</style>
    </button>
  );
}
