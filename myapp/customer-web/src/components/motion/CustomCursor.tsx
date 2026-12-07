import { useEffect, useRef, useState } from 'react';

export function CustomCursor() {
  const dotRef = useRef<HTMLDivElement | null>(null);
  const ringRef = useRef<HTMLDivElement | null>(null);
  const [enabled, setEnabled] = useState(false);
  const [visible, setVisible] = useState(false);
  const [hoverState, setHoverState] = useState<{ active: boolean; label: string }>({
    active: false,
    label: '',
  });

  useEffect(() => {
    const finePointer = window.matchMedia('(hover: hover) and (pointer: fine)');
    const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
    const updateCapability = () => {
      setEnabled(finePointer.matches && !reducedMotion.matches);
    };
    updateCapability();
    finePointer.addEventListener('change', updateCapability);
    reducedMotion.addEventListener('change', updateCapability);
    return () => {
      finePointer.removeEventListener('change', updateCapability);
      reducedMotion.removeEventListener('change', updateCapability);
    };
  }, []);

  useEffect(() => {
    if (!enabled) return;

    let mouseX = -100;
    let mouseY = -100;
    let ringX = -100;
    let ringY = -100;
    let rafId = 0;

    const onMouseMove = (e: MouseEvent) => {
      mouseX = e.clientX;
      mouseY = e.clientY;
      if (!visible) setVisible(true);

      if (dotRef.current) {
        dotRef.current.style.transform = `translate3d(${mouseX}px, ${mouseY}px, 0) translate(-50%, -50%)`;
      }

      const target = e.target as HTMLElement | null;
      const interactive = target?.closest(
        '[data-cursor], a, button, [role="button"], input, select, textarea'
      ) as HTMLElement | null;

      if (interactive) {
        const rawLabel = interactive.getAttribute('data-cursor') || '';
        const displayLabel = rawLabel && rawLabel !== 'pointer' ? rawLabel : '';
        setHoverState((prev) =>
          prev.active && prev.label === displayLabel
            ? prev
            : { active: true, label: displayLabel }
        );
      } else {
        setHoverState((prev) => (prev.active ? { active: false, label: '' } : prev));
      }
    };

    const onMouseLeave = () => setVisible(false);

    const tick = () => {
      ringX += (mouseX - ringX) * 0.19;
      ringY += (mouseY - ringY) * 0.19;
      if (ringRef.current) {
        ringRef.current.style.transform = `translate3d(${ringX.toFixed(1)}px, ${ringY.toFixed(1)}px, 0) translate(-50%, -50%)`;
      }
      rafId = window.requestAnimationFrame(tick);
    };

    window.addEventListener('mousemove', onMouseMove, { passive: true });
    document.addEventListener('mouseleave', onMouseLeave);
    rafId = window.requestAnimationFrame(tick);

    return () => {
      window.cancelAnimationFrame(rafId);
      window.removeEventListener('mousemove', onMouseMove);
      document.removeEventListener('mouseleave', onMouseLeave);
    };
  }, [enabled, visible]);

  if (!enabled) return null;

  const hasLabel = hoverState.label.length > 0;

  return (
    <>
      <div
        ref={dotRef}
        aria-hidden="true"
        className="luxury-cursor-dot"
        style={{
          opacity: visible && !hasLabel ? 1 : 0,
        }}
      />
      <div
        ref={ringRef}
        aria-hidden="true"
        className={`luxury-cursor-ring ${hoverState.active ? 'is-hover' : ''} ${
          hasLabel ? 'has-label' : ''
        }`}
        style={{
          opacity: visible ? 1 : 0,
        }}
      >
        {hasLabel && <span className="font-mono">{hoverState.label}</span>}
      </div>

      <style>{`
        .luxury-cursor-dot {
          position: fixed;
          top: 0;
          left: 0;
          width: 6px;
          height: 6px;
          border-radius: 50%;
          background: var(--gold-300);
          pointer-events: none;
          z-index: 9992;
          transition: opacity 0.2s ease;
          will-change: transform;
        }
        .luxury-cursor-ring {
          position: fixed;
          top: 0;
          left: 0;
          width: 34px;
          height: 34px;
          border-radius: 99px;
          border: 1px solid rgba(200, 164, 107, 0.55);
          pointer-events: none;
          z-index: 9991;
          display: grid;
          place-items: center;
          transition:
            width 0.3s var(--ease-luxury),
            height 0.3s var(--ease-luxury),
            background-color 0.3s ease,
            border-color 0.3s ease,
            opacity 0.25s ease;
          will-change: transform;
        }
        .luxury-cursor-ring.is-hover {
          width: 50px;
          height: 50px;
          background: rgba(200, 164, 107, 0.12);
          border-color: var(--gold-300);
        }
        .luxury-cursor-ring.has-label {
          width: auto;
          min-width: 78px;
          height: 32px;
          padding-inline: 0.7rem;
          background: rgba(200, 164, 107, 0.94);
          border-color: var(--gold-200);
          color: #120e0c;
          box-shadow: 0 8px 24px rgba(0, 0, 0, 0.45);
        }
        .luxury-cursor-ring.has-label span {
          font-size: 0.65rem;
          font-weight: 700;
          letter-spacing: 0.12em;
          text-transform: uppercase;
          white-space: nowrap;
        }
      `}</style>
    </>
  );
}
