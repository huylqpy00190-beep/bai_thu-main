import React, { useRef } from 'react';
import { Link } from 'react-router-dom';

interface MagneticButtonProps {
  children: React.ReactNode;
  variant?: 'gold' | 'wine' | 'outline';
  to?: string;
  href?: string;
  type?: 'button' | 'submit' | 'reset';
  disabled?: boolean;
  loading?: boolean;
  strength?: number;
  className?: string;
  style?: React.CSSProperties;
  cursorLabel?: string;
  onClick?: (e: React.MouseEvent<HTMLElement>) => void;
  ariaLabel?: string;
}

export function MagneticButton({
  children,
  variant = 'gold',
  to,
  href,
  type = 'button',
  disabled = false,
  loading = false,
  strength = 0.08,
  className = '',
  style,
  cursorLabel,
  onClick,
  ariaLabel,
}: MagneticButtonProps) {
  const ref = useRef<HTMLElement | null>(null);

  const handleMouseMove = (e: React.MouseEvent<HTMLElement>) => {
    if (disabled || loading) return;
    if (
      window.matchMedia('(prefers-reduced-motion: reduce)').matches ||
      !window.matchMedia('(hover: hover) and (pointer: fine)').matches
    ) {
      return;
    }
    const el = ref.current;
    if (!el) return;
    const rect = el.getBoundingClientRect();
    const dx = (e.clientX - (rect.left + rect.width / 2)) * strength;
    const dy = (e.clientY - (rect.top + rect.height / 2)) * strength;
    const clampedX = Math.max(-3, Math.min(3, dx));
    const clampedY = Math.max(-2.5, Math.min(2.5, dy));
    el.style.transform = `translate3d(${clampedX.toFixed(1)}px, ${clampedY.toFixed(1)}px, 0)`;
  };

  const handleMouseLeave = () => {
    const el = ref.current;
    if (el) {
      el.style.transform = 'translate3d(0, 0, 0)';
    }
  };

  const classes = `btn-luxury btn-luxury--${variant} ${className}`.trim();
  const content = (
    <>
      {loading && <span className="spinner" aria-hidden="true" />}
      <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.55rem' }}>
        {children}
      </span>
    </>
  );

  if (to) {
    return (
      <Link
        to={to}
        ref={(node) => {
          ref.current = node;
        }}
        className={classes}
        style={style}
        data-cursor={cursorLabel || 'pointer'}
        aria-label={ariaLabel}
        onMouseMove={handleMouseMove}
        onMouseLeave={handleMouseLeave}
        onClick={onClick}
      >
        {content}
      </Link>
    );
  }

  if (href) {
    return (
      <a
        href={href}
        ref={(node) => {
          ref.current = node;
        }}
        className={classes}
        style={style}
        data-cursor={cursorLabel || 'pointer'}
        aria-label={ariaLabel}
        onMouseMove={handleMouseMove}
        onMouseLeave={handleMouseLeave}
        onClick={onClick}
      >
        {content}
      </a>
    );
  }

  return (
    <button
      type={type}
      ref={(node) => {
        ref.current = node;
      }}
      disabled={disabled || loading}
      className={classes}
      style={style}
      data-cursor={cursorLabel || 'pointer'}
      aria-label={ariaLabel}
      onMouseMove={handleMouseMove}
      onMouseLeave={handleMouseLeave}
      onClick={onClick}
    >
      {content}
    </button>
  );
}
