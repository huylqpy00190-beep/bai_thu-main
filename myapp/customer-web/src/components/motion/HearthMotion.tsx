import React, { useEffect, useMemo, useRef, useState } from 'react';

/**
 * First-party, clean-room hospitality motion primitives built exclusively with
 * React 19 and standard Web APIs (IntersectionObserver, CSS3, HTML5 Canvas).
 * Inspired by open-source MIT UI motion patterns — zero commercial React Bits Pro
 * dependencies, zero proprietary registry packages, and zero scroll-jacking.
 */

/* ==========================================================================
   1. SOFT AURORA (Silky Warm Hearth Light Waves — Zero Readability Friction)
   ========================================================================== */
interface SoftAuroraProps {
  intensity?: number;
  className?: string;
}

export function SoftAurora({ intensity = 0.72, className = '' }: SoftAuroraProps) {
  const wrapRef = useRef<HTMLDivElement | null>(null);
  const canvasRef = useRef<HTMLCanvasElement | null>(null);

  useEffect(() => {
    const canvas = canvasRef.current;
    const wrap = wrapRef.current;
    if (!canvas || !wrap) return;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;

    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    let rafId = 0;
    let inView = true;
    let width = 0;
    let height = 0;
    let t = 0;

    const resize = () => {
      const rect = wrap.getBoundingClientRect();
      width = Math.max(220, Math.floor(rect.width * 0.28));
      height = Math.max(140, Math.floor(rect.height * 0.28));
      canvas.width = width;
      canvas.height = height;
    };

    resize();
    window.addEventListener('resize', resize, { passive: true });

    const io = new IntersectionObserver(
      (entries) => {
        inView = entries[0]?.isIntersecting ?? true;
      },
      { threshold: 0.02 }
    );
    io.observe(wrap);

    const ribbons = [
      { color: 'rgba(212, 85, 59, 0.28)', amp: 0.15, freq: 0.012, speed: 0.013, yBase: 0.38 },
      { color: 'rgba(227, 162, 74, 0.25)', amp: 0.13, freq: 0.016, speed: -0.01, yBase: 0.56 },
      { color: 'rgba(246, 212, 150, 0.17)', amp: 0.1, freq: 0.02, speed: 0.016, yBase: 0.28 },
    ];

    const render = () => {
      rafId = window.requestAnimationFrame(render);
      if (!inView || document.hidden) return;
      t += 1;

      ctx.clearRect(0, 0, width, height);
      ctx.globalCompositeOperation = 'lighter';

      for (let r = 0; r < ribbons.length; r++) {
        const rb = ribbons[r];
        ctx.beginPath();
        ctx.moveTo(0, height);
        const step = Math.max(8, Math.floor(width / 24));
        for (let x = 0; x <= width + step; x += step) {
          const w1 = Math.sin(x * rb.freq + t * rb.speed + r * 1.6) * (height * rb.amp);
          const w2 = Math.cos(x * rb.freq * 0.6 - t * rb.speed * 0.8 + r) * (height * rb.amp * 0.5);
          ctx.lineTo(x, height * rb.yBase + w1 + w2);
        }
        ctx.lineTo(width, height);
        ctx.closePath();

        const grad = ctx.createLinearGradient(0, height * 0.08, 0, height * 0.95);
        grad.addColorStop(0, 'rgba(0,0,0,0)');
        grad.addColorStop(0.45, rb.color);
        grad.addColorStop(1, 'rgba(0,0,0,0)');
        ctx.fillStyle = grad;
        ctx.globalAlpha = intensity;
        ctx.fill();
      }
    };

    rafId = window.requestAnimationFrame(render);
    return () => {
      window.cancelAnimationFrame(rafId);
      window.removeEventListener('resize', resize);
      io.disconnect();
    };
  }, [intensity]);

  return (
    <div ref={wrapRef} className={`hm-aurora-wrap ${className}`.trim()} aria-hidden="true">
      <div className="hm-aurora-mesh" style={{ opacity: intensity }} />
      <canvas
        ref={canvasRef}
        className="hm-aurora-canvas"
        style={{ filter: 'blur(22px)', opacity: intensity }}
      />
    </div>
  );
}

/* ==========================================================================
   2. EMBER PARTICLES (Rising Warm Hearth Embers with Gentle Cursor Breeze)
   ========================================================================== */
interface EmberParticlesProps {
  count?: number;
  className?: string;
}

export function EmberParticles({ count = 24, className = '' }: EmberParticlesProps) {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;

    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    let width = 0;
    let height = 0;
    let rafId = 0;
    let inView = true;
    const mouse = { x: -9999, y: -9999 };

    const effectiveCount = window.innerWidth < 768 ? Math.min(12, Math.floor(count * 0.5)) : count;
    const palette = ['#ffe5b4', '#f2c478', '#e3a24a', '#ff8b60'];

    interface Particle {
      x: number;
      y: number;
      vx: number;
      vy: number;
      r: number;
      alpha: number;
      hue: string;
      phase: number;
    }

    let particles: Particle[] = [];

    const initParticles = () => {
      const rect = canvas.parentElement?.getBoundingClientRect();
      width = Math.max(300, Math.floor(rect?.width || window.innerWidth));
      height = Math.max(240, Math.floor(rect?.height || 600));
      const dpr = Math.min(window.devicePixelRatio || 1, 1.75);
      canvas.width = width * dpr;
      canvas.height = height * dpr;
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);

      particles = Array.from({ length: effectiveCount }).map(() => ({
        x: Math.random() * width,
        y: Math.random() * height,
        vx: (Math.random() - 0.5) * 0.26,
        vy: -(0.18 + Math.random() * 0.4),
        r: 1.15 + Math.random() * 2.1,
        alpha: 0.22 + Math.random() * 0.46,
        hue: palette[Math.floor(Math.random() * palette.length)],
        phase: Math.random() * Math.PI * 2,
      }));
    };

    initParticles();

    const onMove = (e: MouseEvent) => {
      if (!inView) return;
      const rect = canvas.getBoundingClientRect();
      mouse.x = e.clientX - rect.left;
      mouse.y = e.clientY - rect.top;
    };

    window.addEventListener('resize', initParticles, { passive: true });
    window.addEventListener('mousemove', onMove, { passive: true });

    const io = new IntersectionObserver(
      (entries) => {
        inView = entries[0]?.isIntersecting ?? true;
      },
      { threshold: 0.04 }
    );
    io.observe(canvas);

    let tick = 0;
    const draw = () => {
      rafId = window.requestAnimationFrame(draw);
      if (!inView || document.hidden) return;
      tick += 0.018;

      ctx.clearRect(0, 0, width, height);

      for (const p of particles) {
        p.x += p.vx + Math.sin(tick + p.phase) * 0.18;
        p.y += p.vy;

        const dx = p.x - mouse.x;
        const dy = p.y - mouse.y;
        const distSq = dx * dx + dy * dy;
        if (distSq < 11000 && distSq > 1) {
          const dist = Math.sqrt(distSq);
          const force = (105 - dist) / 105;
          p.x += (dx / dist) * force * 0.9;
          p.y += (dy / dist) * force * 0.65;
        }

        if (p.y < -10) {
          p.y = height + 8;
          p.x = Math.random() * width;
        }
        if (p.x < -10) p.x = width + 8;
        if (p.x > width + 10) p.x = -8;

        const twinkle = 0.72 + 0.28 * Math.sin(tick * 2 + p.phase);
        ctx.save();
        ctx.globalAlpha = p.alpha * twinkle;
        ctx.fillStyle = p.hue;
        ctx.shadowColor = p.hue;
        ctx.shadowBlur = 8;
        ctx.beginPath();
        ctx.arc(p.x, p.y, p.r, 0, Math.PI * 2);
        ctx.fill();
        ctx.restore();
      }
    };

    rafId = window.requestAnimationFrame(draw);
    return () => {
      window.cancelAnimationFrame(rafId);
      window.removeEventListener('resize', initParticles);
      window.removeEventListener('mousemove', onMove);
      io.disconnect();
    };
  }, [count]);

  return (
    <canvas
      ref={canvasRef}
      className={`hm-particles-canvas ${className}`.trim()}
      aria-hidden="true"
    />
  );
}

/* ==========================================================================
   3. BUTTON SPARK (Tactile Micro-Spark ONLY on Buttons/Chips — Never Inputs!)
   ========================================================================== */
export function ButtonSparkShell({ children }: { children: React.ReactNode }) {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const sparksRef = useRef<Array<{ x: number; y: number; angle: number; startTime: number }>>([]);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    const resize = () => {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      canvas.width = window.innerWidth * dpr;
      canvas.height = window.innerHeight * dpr;
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    };
    resize();
    window.addEventListener('resize', resize, { passive: true });

    let rafId = 0;
    let running = false;
    const duration = 380;
    const sparkRadius = 20;
    const sparkSize = 8;
    const sparkCount = 6;

    const render = (now: number) => {
      ctx.clearRect(0, 0, window.innerWidth, window.innerHeight);
      sparksRef.current = sparksRef.current.filter((sp) => {
        const elapsed = now - sp.startTime;
        if (elapsed >= duration) return false;
        const progress = elapsed / duration;
        const eased = progress * (2 - progress);
        const dist = eased * sparkRadius;
        const lineLen = sparkSize * (1 - eased);

        ctx.strokeStyle = '#f2c478';
        ctx.lineWidth = 1.6;
        ctx.lineCap = 'round';
        ctx.globalAlpha = (1 - progress) * 0.85;
        ctx.beginPath();
        ctx.moveTo(sp.x + dist * Math.cos(sp.angle), sp.y + dist * Math.sin(sp.angle));
        ctx.lineTo(
          sp.x + (dist + lineLen) * Math.cos(sp.angle),
          sp.y + (dist + lineLen) * Math.sin(sp.angle)
        );
        ctx.stroke();
        return true;
      });

      if (sparksRef.current.length > 0) {
        rafId = window.requestAnimationFrame(render);
      } else {
        running = false;
      }
    };

    const onPointerDown = (e: PointerEvent) => {
      const target = e.target as HTMLElement | null;
      if (!target) return;
      // Only fire tactile spark on interactive buttons/links/chips, NEVER on text inputs or blank page
      if (target.closest('input, textarea, select, label')) return;
      const actionable = target.closest(
        'button, a.btn-luxury, .quick-chip, .cat-tab, .filter-pill, .area-choice, .time-slot-btn, .coupon-ticket'
      );
      if (!actionable) return;

      const now = performance.now();
      for (let i = 0; i < sparkCount; i++) {
        sparksRef.current.push({
          x: e.clientX,
          y: e.clientY,
          angle: (2 * Math.PI * i) / sparkCount + (Math.random() * 0.16 - 0.08),
          startTime: now,
        });
      }
      if (!running) {
        running = true;
        rafId = window.requestAnimationFrame(render);
      }
    };

    window.addEventListener('pointerdown', onPointerDown, { passive: true });
    return () => {
      window.cancelAnimationFrame(rafId);
      window.removeEventListener('resize', resize);
      window.removeEventListener('pointerdown', onPointerDown);
    };
  }, []);

  return (
    <>
      {children}
      <canvas
        ref={canvasRef}
        aria-hidden="true"
        style={{
          position: 'fixed',
          inset: 0,
          width: '100vw',
          height: '100vh',
          pointerEvents: 'none',
          zIndex: 9994,
        }}
      />
    </>
  );
}

/* ==========================================================================
   4. BLUR TEXT, SHINY TEXT & ACCENT TEXT
   ========================================================================== */
interface BlurTextProps {
  lines: string[];
  as?: 'h1' | 'h2' | 'h3';
  align?: 'left' | 'center';
  baseDelayMs?: number;
  stepDelayMs?: number;
  highlightLastLine?: boolean;
  className?: string;
  style?: React.CSSProperties;
}

export function BlurText({
  lines,
  as: Tag = 'h2',
  align = 'left',
  baseDelayMs = 40,
  stepDelayMs = 40,
  highlightLastLine = false,
  className = '',
  style,
}: BlurTextProps) {
  const ref = useRef<HTMLHeadingElement | null>(null);
  const [visible, setVisible] = useState(false);

  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      setVisible(true);
      return;
    }
    const io = new IntersectionObserver(
      (entries) => {
        if (entries[0]?.isIntersecting) {
          setVisible(true);
          io.disconnect();
        }
      },
      { threshold: 0.1 }
    );
    io.observe(el);
    return () => io.disconnect();
  }, [lines]);

  let wordCounter = 0;

  return (
    <Tag
      ref={ref}
      className={`font-display ${className}`.trim()}
      style={{
        display: 'flex',
        flexDirection: 'column',
        alignItems: align === 'center' ? 'center' : 'flex-start',
        ...style,
      }}
    >
      {lines.map((line, lineIdx) => {
        const words = line.trim().split(/ +/).filter(Boolean);
        const isAccentLine = highlightLastLine && lineIdx === lines.length - 1;
        return (
          <span
            key={`${lineIdx}-${line}`}
            className={`hm-blur-text ${align === 'center' ? 'hm-blur-text--center' : ''} ${
              visible ? 'is-visible' : ''
            }`}
          >
            {words.map((w, wIdx) => {
              const delay = Math.min(420, baseDelayMs + wordCounter * stepDelayMs);
              wordCounter += 1;
              return (
                <span
                  key={`${wIdx}-${w}`}
                  className={`hm-blur-word ${isAccentLine ? 'hm-accent-text' : ''}`}
                  style={{ ['--hm-word-delay' as string]: `${delay}ms` }}
                >
                  {w}
                </span>
              );
            })}
          </span>
        );
      })}
    </Tag>
  );
}

export function ShinyText({
  children,
  speedSec = 5.4,
  className = '',
}: {
  children: React.ReactNode;
  speedSec?: number;
  className?: string;
}) {
  return (
    <span
      className={`hm-shiny-text ${className}`.trim()}
      style={{ ['--hm-shiny-speed' as string]: `${speedSec}s` }}
    >
      {children}
    </span>
  );
}

export function AccentText({
  children,
  className = '',
}: {
  children: React.ReactNode;
  className?: string;
}) {
  return <span className={`hm-accent-text ${className}`.trim()}>{children}</span>;
}

/* ==========================================================================
   5. CIRCULAR TEXT (Rotating 360° Artisanal Emblem)
   ========================================================================== */
interface CircularTextProps {
  text: string;
  size?: number;
  spinDurationSec?: number;
  centerIcon?: React.ReactNode;
  className?: string;
}

export function CircularText({
  text,
  size = 102,
  spinDurationSec = 24,
  centerIcon,
  className = '',
}: CircularTextProps) {
  const chars = useMemo(() => Array.from(text), [text]);
  const degStep = 360 / Math.max(1, chars.length);
  const originPx = Math.round(size / 2 - 7);

  return (
    <div
      className={`hm-circular-stamp ${className}`.trim()}
      style={{
        width: `${size}px`,
        height: `${size}px`,
        ['--hm-spin-dur' as string]: `${spinDurationSec}s`,
        ['--hm-ring-origin' as string]: `${originPx}px`,
      }}
      aria-hidden="true"
    >
      <div className="hm-circular-stamp__ring">
        {chars.map((ch, idx) => (
          <span
            key={idx}
            className="hm-circular-stamp__char"
            style={{ transform: `rotate(${(idx * degStep).toFixed(2)}deg)` }}
          >
            {ch}
          </span>
        ))}
      </div>
      {centerIcon && <div className="hm-circular-stamp__core">{centerIcon}</div>}
    </div>
  );
}

/* ==========================================================================
   6. COUNT UP (Smooth Viewport Counter)
   ========================================================================== */
interface CountUpProps {
  to: number;
  from?: number;
  durationMs?: number;
  prefix?: string;
  suffix?: string;
  className?: string;
}

export function CountUp({
  to,
  from = 0,
  durationMs = 1200,
  prefix = '',
  suffix = '',
  className = '',
}: CountUpProps) {
  const ref = useRef<HTMLSpanElement | null>(null);
  const [val, setVal] = useState(from);

  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      setVal(to);
      return;
    }

    let rafId = 0;
    const io = new IntersectionObserver(
      (entries) => {
        if (!entries[0]?.isIntersecting) return;
        io.disconnect();
        const start = performance.now();
        const step = (now: number) => {
          const t = Math.min(1, (now - start) / durationMs);
          const eased = 1 - Math.pow(1 - t, 3);
          setVal(t >= 1 ? to : Math.round(from + (to - from) * eased));
          if (t < 1) {
            rafId = window.requestAnimationFrame(step);
          }
        };
        rafId = window.requestAnimationFrame(step);
      },
      { threshold: 0.2 }
    );
    io.observe(el);
    return () => {
      window.cancelAnimationFrame(rafId);
      io.disconnect();
    };
  }, [to, from, durationMs]);

  return (
    <span ref={ref} className={className}>
      {prefix}
      {val}
      {suffix}
    </span>
  );
}

/* ==========================================================================
   7. SPOTLIGHT CARD (Cursor-Tracking Radial Illumination + Optional Glare)
   ========================================================================== */
interface SpotlightCardProps extends React.HTMLAttributes<HTMLElement> {
  as?: 'div' | 'article' | 'section';
  spotlightColor?: string;
  spotlightBorder?: string;
  glareSheen?: boolean;
  children: React.ReactNode;
}

export function SpotlightCard({
  as: Tag = 'div',
  spotlightColor,
  spotlightBorder,
  glareSheen = false,
  className = '',
  style,
  children,
  onMouseMove,
  onMouseEnter,
  onMouseLeave,
  ...rest
}: SpotlightCardProps) {
  const ref = useRef<HTMLElement | null>(null);

  const handleMove = (e: React.MouseEvent<HTMLElement>) => {
    const el = ref.current;
    if (el) {
      const rect = el.getBoundingClientRect();
      el.style.setProperty('--hm-spot-x', `${(e.clientX - rect.left).toFixed(1)}px`);
      el.style.setProperty('--hm-spot-y', `${(e.clientY - rect.top).toFixed(1)}px`);
      el.style.setProperty('--hm-spot-opacity', '1');
    }
    onMouseMove?.(e);
  };

  const handleEnter = (e: React.MouseEvent<HTMLElement>) => {
    ref.current?.style.setProperty('--hm-spot-opacity', '1');
    onMouseEnter?.(e);
  };

  const handleLeave = (e: React.MouseEvent<HTMLElement>) => {
    ref.current?.style.setProperty('--hm-spot-opacity', '0');
    onMouseLeave?.(e);
  };

  return React.createElement(
    Tag,
    {
      ref,
      className: `hm-spotlight-card ${glareSheen ? 'hm-glare-sheen' : ''} ${className}`.trim(),
      style: {
        ...style,
        ...(spotlightColor ? { ['--hm-spot-color' as string]: spotlightColor } : {}),
        ...(spotlightBorder ? { ['--hm-spot-border' as string]: spotlightBorder } : {}),
      },
      onMouseMove: handleMove,
      onMouseEnter: handleEnter,
      onMouseLeave: handleLeave,
      ...rest,
    },
    children
  );
}

/* ==========================================================================
   8. TILTED CARD (3D Perspective + Specular Glare — Showcase Frames Only)
   ========================================================================== */
interface TiltedCardProps {
  children: React.ReactNode;
  maxTiltDeg?: number;
  scaleOnHover?: number;
  className?: string;
  innerClassName?: string;
  style?: React.CSSProperties;
}

export function TiltedCard({
  children,
  maxTiltDeg = 6.5,
  scaleOnHover = 1.015,
  className = '',
  innerClassName = '',
  style,
}: TiltedCardProps) {
  const innerRef = useRef<HTMLDivElement | null>(null);
  const [resetting, setResetting] = useState(true);

  const handleMove = (e: React.MouseEvent<HTMLDivElement>) => {
    if (window.matchMedia('(hover: none), (prefers-reduced-motion: reduce)').matches) return;
    const el = innerRef.current;
    if (!el) return;
    if (resetting) setResetting(false);

    const rect = el.getBoundingClientRect();
    const px = (e.clientX - rect.left) / Math.max(1, rect.width);
    const py = (e.clientY - rect.top) / Math.max(1, rect.height);

    const rotY = (px - 0.5) * 2 * maxTiltDeg;
    const rotX = (0.5 - py) * 2 * maxTiltDeg;

    el.style.transform = `rotateX(${rotX.toFixed(2)}deg) rotateY(${rotY.toFixed(2)}deg) scale3d(${scaleOnHover}, ${scaleOnHover}, 1)`;
    el.style.setProperty('--hm-glare-x', `${(px * 100).toFixed(1)}%`);
    el.style.setProperty('--hm-glare-y', `${(py * 100).toFixed(1)}%`);
    el.style.setProperty('--hm-glare-opacity', '1');
  };

  const handleLeave = () => {
    const el = innerRef.current;
    if (!el) return;
    setResetting(true);
    el.style.transform = 'rotateX(0deg) rotateY(0deg) scale3d(1, 1, 1)';
    el.style.setProperty('--hm-glare-opacity', '0');
  };

  return (
    <div
      className={`hm-tilt-perspective ${className}`.trim()}
      style={style}
      onMouseMove={handleMove}
      onMouseLeave={handleLeave}
    >
      <div
        ref={innerRef}
        className={`hm-tilt-inner ${resetting ? 'is-resetting' : ''} ${innerClassName}`.trim()}
      >
        {children}
        <div className="hm-tilt-glare" aria-hidden="true" />
      </div>
    </div>
  );
}

/* ==========================================================================
   9. STAR BORDER (Calm Orbiting Golden Beam for Key CTA & Invitation Frames)
   ========================================================================== */
interface StarBorderProps {
  children: React.ReactNode;
  block?: boolean;
  radius?: string;
  speedSec?: number;
  background?: string;
  className?: string;
  style?: React.CSSProperties;
}

export function StarBorder({
  children,
  block = false,
  radius = '999px',
  speedSec = 7,
  background,
  className = '',
  style,
}: StarBorderProps) {
  return (
    <div
      className={`hm-star-border ${block ? 'hm-star-border--block' : ''} ${className}`.trim()}
      style={{
        ['--hm-star-radius' as string]: radius,
        ['--hm-star-speed' as string]: `${speedSec}s`,
        ...(background ? { ['--hm-star-bg' as string]: background } : {}),
        ...style,
      }}
    >
      <span className="hm-star-border__beam" aria-hidden="true" />
      <div className="hm-star-border__inner">{children}</div>
    </div>
  );
}

/* ==========================================================================
   10. INFINITE MARQUEE (Pause-on-Hover Smooth Culinary Ribbon)
   ========================================================================== */
interface InfiniteMarqueeProps {
  items: React.ReactNode[];
  durationSec?: number;
  className?: string;
}

export function InfiniteMarquee({
  items,
  durationSec = 36,
  className = '',
}: InfiniteMarqueeProps) {
  return (
    <div
      className={`hm-marquee ${className}`.trim()}
      style={{ ['--hm-marquee-dur' as string]: `${durationSec}s` }}
      aria-hidden="true"
    >
      <div className="hm-marquee__track">
        <div className="hm-marquee__group">
          {items.map((node, idx) => (
            <React.Fragment key={`a-${idx}`}>{node}</React.Fragment>
          ))}
        </div>
        <div className="hm-marquee__group">
          {items.map((node, idx) => (
            <React.Fragment key={`b-${idx}`}>{node}</React.Fragment>
          ))}
        </div>
      </div>
    </div>
  );
}
