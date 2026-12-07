import React, { useEffect, useState } from 'react';
import { useLocation } from 'react-router-dom';

export function PageTransitionShell({ children }: { children: React.ReactNode }) {
  const location = useLocation();
  const [animKey, setAnimKey] = useState(location.pathname);

  useEffect(() => {
    setAnimKey(location.pathname);
    window.scrollTo({ top: 0, left: 0, behavior: 'auto' });
  }, [location.pathname]);

  return (
    <div key={animKey} className="page-transition-stage">
      {children}
      <style>{`
        .page-transition-stage {
          animation: pageEditorialEnter 0.52s var(--ease-luxury);
        }
        @keyframes pageEditorialEnter {
          from {
            opacity: 0;
            transform: translate3d(0, 14px, 0);
          }
          to {
            opacity: 1;
            transform: translate3d(0, 0, 0);
          }
        }
      `}</style>
    </div>
  );
}
