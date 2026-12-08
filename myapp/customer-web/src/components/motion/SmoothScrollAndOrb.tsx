import { useEffect, useState } from 'react';
import { ArrowUp } from 'lucide-react';
import { useCart } from '../../context/CartContext';
import { useStore } from '../../context/StoreContext';
import { useLanguage } from '../../i18n/LanguageContext';

/**
 * Lightweight Back-To-Top progress button using 100% native browser scrolling
 * (zero wheel event interception / zero scroll-jacking for effortless usability).
 */
export function SmoothScrollAndOrb() {
  const { isCartOpen } = useCart();
  const { activeDishId } = useStore();
  const { tr } = useLanguage();
  const [showOrb, setShowOrb] = useState(false);
  const [pct, setPct] = useState(0);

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

  const radius = 19;
  const circumference = 2 * Math.PI * radius;
  const strokeOffset = circumference - (pct / 100) * circumference;

  const drawerOpen = isCartOpen || activeDishId != null;

  return (
    <button
      type="button"
      aria-label={tr('Nach oben scrollen', 'Scroll to top', 'Cuộn lên đầu trang')}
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
          transition: opacity 0.3s ease, transform 0.3s var(--ease-luxury);
        }
        .scroll-top-orb.is-visible {
          opacity: 1;
          pointer-events: auto;
          transform: translate3d(0, 0, 0) scale(1);
        }
        .scroll-top-orb:hover {
          transform: translate3d(0, -2px, 0) scale(1.04);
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
