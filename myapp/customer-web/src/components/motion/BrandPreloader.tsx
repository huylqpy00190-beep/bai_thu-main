import { useEffect, useState } from 'react';
import { useStore } from '../../context/StoreContext';

const PRELOADER_SESSION_KEY = 'lame_preloader_done_v1';

export function BrandPreloader() {
  const { store } = useStore();
  const [phase, setPhase] = useState<'active' | 'curtain' | 'gone'>(() => {
    if (typeof window === 'undefined') return 'gone';
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return 'gone';
    try {
      if (sessionStorage.getItem(PRELOADER_SESSION_KEY) === '1') return 'gone';
    } catch {
      // ignore
    }
    return 'active';
  });
  const [progress, setProgress] = useState(12);

  useEffect(() => {
    if (phase === 'gone') return;

    const tick1 = window.setTimeout(() => setProgress(58), 180);
    const tick2 = window.setTimeout(() => setProgress(92), 520);
    const tick3 = window.setTimeout(() => {
      setProgress(100);
      setPhase('curtain');
      try {
        sessionStorage.setItem(PRELOADER_SESSION_KEY, '1');
      } catch {
        // ignore
      }
    }, 880);
    const tick4 = window.setTimeout(() => setPhase('gone'), 1550);

    return () => {
      window.clearTimeout(tick1);
      window.clearTimeout(tick2);
      window.clearTimeout(tick3);
      window.clearTimeout(tick4);
    };
  }, [phase]);

  if (phase === 'gone') return null;

  return (
    <div
      className={`brand-preloader ${phase === 'curtain' ? 'is-lifting' : ''}`}
      aria-hidden="true"
    >
      <div className="brand-preloader__inner">
        <svg
          width="54"
          height="54"
          viewBox="0 0 48 48"
          fill="none"
          className="brand-preloader__crest"
        >
          <circle
            cx="24"
            cy="24"
            r="22"
            stroke="rgba(200, 164, 107, 0.35)"
            strokeWidth="1"
          />
          <path
            d="M24 10C24 10 33 18.5 33 26.5C33 31.7467 28.9706 36 24 36C19.0294 36 15 31.7467 15 26.5C15 22.4 17.6 18.5 20.5 16C20.1 19.2 21.8 21.5 24 22.5C22.8 18.4 24 10 24 10Z"
            stroke="#DFC291"
            strokeWidth="1.5"
            strokeLinecap="round"
            strokeLinejoin="round"
            className="brand-preloader__flame"
          />
        </svg>

        <div className="brand-preloader__title font-display">
          {store.store_name || "L'Âme & Lửa"}
        </div>
        <div className="brand-preloader__sub font-mono">
          CONTEMPORARY WOOD-FIRE GASTRONOMY
        </div>

        <div className="brand-preloader__bar">
          <div
            className="brand-preloader__bar-fill"
            style={{ transform: `scaleX(${progress / 100})` }}
          />
        </div>
        <div className="brand-preloader__pct font-mono">{progress}%</div>
      </div>

      <style>{`
        .brand-preloader {
          position: fixed;
          inset: 0;
          z-index: 9995;
          background: radial-gradient(circle at 50% 45%, #191412 0%, #090807 80%);
          display: grid;
          place-items: center;
          transition: transform 0.68s var(--ease-luxury), opacity 0.55s ease;
          will-change: transform;
        }
        .brand-preloader.is-lifting {
          transform: translate3d(0, -102%, 0);
        }
        .brand-preloader__inner {
          display: flex;
          flex-direction: column;
          align-items: center;
          text-align: center;
          padding: 2rem;
        }
        .brand-preloader__flame {
          stroke-dasharray: 110;
          stroke-dashoffset: 110;
          animation: drawFlame 0.85s var(--ease-luxury) forwards;
        }
        @keyframes drawFlame {
          to { stroke-dashoffset: 0; }
        }
        .brand-preloader__title {
          margin-top: 1.1rem;
          font-size: clamp(2.1rem, 4vw, 3.1rem);
          letter-spacing: 0.05em;
          color: var(--text-primary);
        }
        .brand-preloader__sub {
          margin-top: 0.35rem;
          font-size: 0.68rem;
          letter-spacing: 0.26em;
          color: var(--gold-400);
        }
        .brand-preloader__bar {
          margin-top: 1.65rem;
          width: 180px;
          height: 1.5px;
          background: rgba(255, 255, 255, 0.08);
          overflow: hidden;
        }
        .brand-preloader__bar-fill {
          width: 100%;
          height: 100%;
          background: linear-gradient(90deg, var(--wine-400), var(--gold-300));
          transform-origin: left center;
          transition: transform 0.32s var(--ease-luxury);
        }
        .brand-preloader__pct {
          margin-top: 0.55rem;
          font-size: 0.7rem;
          letter-spacing: 0.16em;
          color: var(--text-muted);
        }
      `}</style>
    </div>
  );
}
