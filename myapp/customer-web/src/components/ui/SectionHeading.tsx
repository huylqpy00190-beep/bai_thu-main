import { Reveal, SplitTextHeading } from './Reveal';

interface SectionHeadingProps {
  eyebrow: string;
  titleLines: string[];
  subtitle?: string;
  align?: 'left' | 'center';
  as?: 'h1' | 'h2';
}

export function SectionHeading({
  eyebrow,
  titleLines,
  subtitle,
  align = 'left',
  as = 'h2',
}: SectionHeadingProps) {
  const isCenter = align === 'center';
  return (
    <div
      style={{
        display: 'flex',
        flexDirection: 'column',
        alignItems: isCenter ? 'center' : 'flex-start',
        textAlign: isCenter ? 'center' : 'left',
        gap: '0.9rem',
        maxWidth: isCenter ? '760px' : '680px',
        marginInline: isCenter ? 'auto' : undefined,
      }}
    >
      <Reveal>
        <span className="eyebrow">{eyebrow}</span>
      </Reveal>
      <SplitTextHeading
        as={as}
        lines={titleLines}
        style={{
          fontSize: as === 'h1' ? 'var(--fs-h1)' : 'var(--fs-h2)',
        }}
      />
      {subtitle && (
        <Reveal delayMs={180}>
          <p
            className="text-secondary"
            style={{
              fontSize: 'var(--fs-lead)',
              lineHeight: 1.7,
              color: 'inherit',
              opacity: 0.82,
            }}
          >
            {subtitle}
          </p>
        </Reveal>
      )}
    </div>
  );
}
