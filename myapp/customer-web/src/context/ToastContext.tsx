import React, { createContext, useCallback, useContext, useState } from 'react';
import { CheckCircle2, AlertCircle, Sparkles, X } from 'lucide-react';

export type ToastKind = 'success' | 'error' | 'info';

interface ToastItem {
  id: number;
  kind: ToastKind;
  title: string;
  description?: string;
}

interface ToastContextValue {
  notify: (title: string, options?: { kind?: ToastKind; description?: string }) => void;
}

const ToastContext = createContext<ToastContextValue>({
  notify: () => {},
});

export function ToastProvider({ children }: { children: React.ReactNode }) {
  const [toasts, setToasts] = useState<ToastItem[]>([]);

  const dismiss = useCallback((id: number) => {
    setToasts((prev) => prev.filter((t) => t.id !== id));
  }, []);

  const notify = useCallback(
    (title: string, options?: { kind?: ToastKind; description?: string }) => {
      const id = Date.now() + Math.floor(Math.random() * 1000);
      const item: ToastItem = {
        id,
        kind: options?.kind ?? 'info',
        title,
        description: options?.description,
      };
      setToasts((prev) => [...prev.slice(-3), item]);
      window.setTimeout(() => dismiss(id), 4800);
    },
    [dismiss]
  );

  return (
    <ToastContext.Provider value={{ notify }}>
      {children}
      <div
        aria-live="polite"
        style={{
          position: 'fixed',
          right: 'clamp(1rem, 2.5vw, 2rem)',
          bottom: 'clamp(5.2rem, 4vw, 2rem)',
          zIndex: 9980,
          display: 'flex',
          flexDirection: 'column',
          gap: '0.75rem',
          maxWidth: '400px',
          width: 'calc(100vw - 2rem)',
          pointerEvents: 'none',
        }}
      >
        {toasts.map((t) => {
          const borderColor =
            t.kind === 'success'
              ? 'rgba(56, 161, 121, 0.5)'
              : t.kind === 'error'
                ? 'rgba(214, 69, 86, 0.55)'
                : 'var(--gold-border-strong)';
          return (
            <div
              key={t.id}
              role="status"
              style={{
                pointerEvents: 'auto',
                display: 'flex',
                alignItems: 'flex-start',
                gap: '0.8rem',
                padding: '0.95rem 1.1rem',
                borderRadius: '12px',
                background: 'rgba(20, 17, 15, 0.96)',
                backdropFilter: 'blur(16px)',
                border: `1px solid ${borderColor}`,
                boxShadow: 'var(--shadow-luxury)',
                animation: 'toastSlideIn 0.35s var(--ease-luxury)',
              }}
            >
              <span style={{ marginTop: '2px', flexShrink: 0 }}>
                {t.kind === 'success' ? (
                  <CheckCircle2 size={19} color="#34d399" />
                ) : t.kind === 'error' ? (
                  <AlertCircle size={19} color="#f27483" />
                ) : (
                  <Sparkles size={19} color="var(--gold-300)" />
                )}
              </span>
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ fontSize: '0.88rem', fontWeight: 600, color: 'var(--text-primary)' }}>
                  {t.title}
                </div>
                {t.description && (
                  <div
                    style={{
                      fontSize: '0.8rem',
                      color: 'var(--text-secondary)',
                      marginTop: '0.2rem',
                      lineHeight: 1.45,
                    }}
                  >
                    {t.description}
                  </div>
                )}
              </div>
              <button
                type="button"
                aria-label="Đóng thông báo"
                onClick={() => dismiss(t.id)}
                style={{
                  color: 'var(--text-muted)',
                  padding: '2px',
                }}
              >
                <X size={15} />
              </button>
            </div>
          );
        })}
      </div>
      <style>{`
        @keyframes toastSlideIn {
          from { opacity: 0; transform: translate3d(0, 16px, 0) scale(0.97); }
          to { opacity: 1; transform: translate3d(0, 0, 0) scale(1); }
        }
      `}</style>
    </ToastContext.Provider>
  );
}

export function useToast() {
  return useContext(ToastContext);
}
