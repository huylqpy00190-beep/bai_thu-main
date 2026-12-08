import { Reveal } from './Reveal';
import { BlurText, ShinyText } from '../motion/HearthMotion';

interface SectionHeadingProps {
  eyebrow: string;
  titleLines: string[];
  subtitle?: string;
  align?: 'left' | 'center';
  as?: 'h1' | 'h2';
  highlightLastLine?: boolean;
  maxWidth?: string;
  titleFontSize?: string;
}

export function SectionHeading({
  eyebrow,
  titleLines,
  subtitle,
  align = 'left',
  as = 'h2',
  highlightLastLine = true,
  maxWidth,
  titleFontSize,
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
        maxWidth: maxWidth ?? (isCenter ? '780px' : '720px'),
        marginInline: isCenter ? 'auto' : undefined,
      }}
    >
      <Reveal>
        <span className="eyebrow">
          <ShinyText>{eyebrow}</ShinyText>
        </span>
      </Reveal>
      <BlurText
        as={as}
        align={align}
        lines={titleLines}
        highlightLastLine={highlightLastLine}
        stepDelayMs={as === 'h1' ? 34 : 22}
        style={{
          fontSize: titleFontSize ?? (as === 'h1' ? 'var(--fs-h1)' : 'var(--fs-h2)'),
        }}
      />
      {subtitle && (
        <Reveal delayMs={110}>
          <p
            className="text-secondary"
            style={{
              fontSize: 'var(--fs-lead)',
              lineHeight: 1.7,
              color: 'inherit',
              opacity: 0.86,
            }}
          >
            {subtitle}
          </p>
        </Reveal>
      )}
    </div>
  );
}
