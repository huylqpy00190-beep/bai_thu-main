import React, { useEffect, useRef, useState } from 'react';

interface RevealProps {
  children: React.ReactNode;
  delayMs?: number;
  className?: string;
  style?: React.CSSProperties;
  threshold?: number;
}

export function Reveal({
  children,
  delayMs = 0,
  className = '',
  style,
  threshold = 0.14,
}: RevealProps) {
  const ref = useRef<HTMLDivElement | null>(null);
  const [visible, setVisible] = useState<boolean>(false);

  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      setVisible(true);
      return;
    }
    const observer = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (entry.isIntersecting) {
            setVisible(true);
            observer.unobserve(entry.target);
          }
        }
      },
      { threshold: Math.min(threshold, 0.05), rootMargin: '0px 0px 48px 0px' }
    );
    observer.observe(el);
    return () => observer.disconnect();
  }, [threshold]);

  return (
    <div
      ref={ref}
      className={`reveal-block ${visible ? 'is-visible' : ''} ${className}`.trim()}
      style={{
        ...style,
        ['--reveal-delay' as string]: `${delayMs}ms`,
      }}
    >
      {children}
    </div>
  );
}

interface SplitTextHeadingProps {
  lines: string[];
  as?: 'h1' | 'h2' | 'h3';
  className?: string;
  style?: React.CSSProperties;
  baseDelayMs?: number;
}

export function SplitTextHeading({
  lines,
  as: Tag = 'h2',
  className = '',
  style,
  baseDelayMs = 0,
}: SplitTextHeadingProps) {
  const ref = useRef<HTMLHeadingElement | null>(null);
  const [visible, setVisible] = useState<boolean>(false);

  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      setVisible(true);
      return;
    }
    const observer = new IntersectionObserver(
      (entries) => {
        if (entries[0]?.isIntersecting) {
          setVisible(true);
          observer.disconnect();
        }
      },
      { threshold: 0.15 }
    );
    observer.observe(el);
    return () => observer.disconnect();
  }, []);

  return (
    <Tag
      ref={ref}
      className={`font-display ${visible ? 'is-visible' : ''} ${className}`.trim()}
      style={style}
    >
      {lines.map((line, idx) => (
        <span key={idx} className="split-line-mask">
          <span
            className="split-line-inner"
            style={{
              ['--line-delay' as string]: `${baseDelayMs + idx * 115}ms`,
            }}
          >
            {line}
          </span>
        </span>
      ))}
    </Tag>
  );
}

interface ParallaxImageProps {
  src: string;
  alt: string;
  aspectRatio?: string;
  speed?: number;
  cursorLabel?: string;
  className?: string;
  style?: React.CSSProperties;
  priority?: boolean;
}

export function ParallaxImage({
  src,
  alt,
  aspectRatio = '4 / 5',
  speed = 0.09,
  cursorLabel,
  className = '',
  style,
  priority = false,
}: ParallaxImageProps) {
  const wrapRef = useRef<HTMLDivElement | null>(null);
  const imgRef = useRef<HTMLImageElement | null>(null);

  useEffect(() => {
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    let rafId: number | null = null;

    const update = () => {
      rafId = null;
      const wrap = wrapRef.current;
      const img = imgRef.current;
      if (!wrap || !img) return;
      const rect = wrap.getBoundingClientRect();
      const vh = window.innerHeight;
      if (rect.bottom < -100 || rect.top > vh + 100) return;
      const progress = (rect.top + rect.height / 2 - vh / 2) / vh;
      const effectiveSpeed = window.innerWidth < 768 ? speed * 0.45 : speed;
      const offsetPx = Math.max(-42, Math.min(42, -progress * vh * effectiveSpeed));
      img.style.transform = `translate3d(0, ${offsetPx.toFixed(1)}px, 0) scale(1.12)`;
    };

    const onScroll = () => {
      if (rafId == null) {
        rafId = window.requestAnimationFrame(update);
      }
    };

    update();
    window.addEventListener('scroll', onScroll, { passive: true });
    window.addEventListener('resize', onScroll, { passive: true });
    return () => {
      if (rafId != null) window.cancelAnimationFrame(rafId);
      window.removeEventListener('scroll', onScroll);
      window.removeEventListener('resize', onScroll);
    };
  }, [speed]);

  return (
    <div
      ref={wrapRef}
      data-cursor={cursorLabel}
      className={`luxury-img-wrap ${className}`.trim()}
      style={{
        aspectRatio,
        borderRadius: 'var(--radius-md)',
        ...style,
      }}
    >
      <img
        ref={imgRef}
        src={src}
        alt={alt}
        loading={priority ? 'eager' : 'lazy'}
        decoding="async"
        style={{
          width: '100%',
          height: '100%',
          objectFit: 'cover',
          transform: 'translate3d(0, 0, 0) scale(1.12)',
          willChange: 'transform',
        }}
      />
    </div>
  );
}
