import { useEffect, useState } from 'react';
import { X, Clock, Flame, Sparkles, Plus, Minus, ShoppingBag, Check } from 'lucide-react';
import { useStore } from '../../context/StoreContext';
import { useCart } from '../../context/CartContext';
import { useToast } from '../../context/ToastContext';
import { ApiService, formatCurrency, resolveMediaUrl, toBool } from '../../services/api';
import type { ProductDetail } from '../../types/models';
import { useLanguage } from '../../i18n/LanguageContext';

export function DishDetailModal() {
  const { activeDishId, closeDishDetail, openDishDetail } = useStore();
  const { addItem, openCart } = useCart();
  const { notify } = useToast();
  const { tr, td } = useLanguage();

  const [detail, setDetail] = useState<ProductDetail | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [qty, setQty] = useState(1);
  const [selectedNotes, setSelectedNotes] = useState<string[]>([]);
  const [customNote, setCustomNote] = useState('');

  useEffect(() => {
    if (!activeDishId) {
      setDetail(null);
      return;
    }
    let cancelled = false;
    setLoading(true);
    setError(null);
    setQty(1);
    setSelectedNotes([]);
    setCustomNote('');

    ApiService.getProductDetail(activeDishId)
      .then((res) => {
        if (!cancelled) {
          setDetail(res);
          setLoading(false);
        }
      })
      .catch((err) => {
        if (!cancelled) {
          setError(
            err instanceof Error
              ? err.message
              : tr('Gerichtsdaten konnten nicht geladen werden.', 'Could not load dish details.', 'Không tải được thông tin món ăn.')
          );
          setLoading(false);
        }
      });

    return () => {
      cancelled = true;
    };
  }, [activeDishId, tr]);

  useEffect(() => {
    if (!activeDishId) return;
    document.body.style.overflow = 'hidden';
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') closeDishDetail();
    };
    window.addEventListener('keydown', onKeyDown);
    return () => {
      document.body.style.overflow = '';
      window.removeEventListener('keydown', onKeyDown);
    };
  }, [activeDishId, closeDishDetail]);

  if (!activeDishId) return null;

  const toggleNote = (content: string) => {
    setSelectedNotes((prev) =>
      prev.includes(content) ? prev.filter((n) => n !== content) : [...prev, content]
    );
  };

  const handleAdd = () => {
    if (!detail) return;
    const combinedNote = [...selectedNotes, customNote.trim()]
      .filter(Boolean)
      .join(', ');
    const ok = addItem(detail, qty, combinedNote);
    if (ok) {
      notify(
        tr(
          `${qty}x ${td(detail.product_name)} hinzugefügt`,
          `Added ${qty}x ${td(detail.product_name)}`,
          `Đã thêm ${qty}x ${detail.product_name}`
        ),
        {
          kind: 'success',
          description: combinedNote
            ? `${tr('Küchennotiz', 'Kitchen note', 'Ghi chú cho bếp')}: ${combinedNote}`
            : tr('Zu Ihrer Auswahl hinzugefügt.', 'Added to your order.', 'Món đã được thêm vào giỏ món của bạn.'),
        }
      );
      closeDishDetail();
      openCart();
    } else {
      notify(
        tr(
          'Menge überschreitet die aktuelle Tagesverfügbarkeit',
          'Quantity exceeds current daily availability',
          'Số lượng vượt quá số phần hiện còn trong ngày'
        ),
        { kind: 'error' }
      );
    }
  };

  const maxStock = detail ? Math.max(0, Math.floor(detail.stock_quantity)) : 0;
  const tags = detail?.dietary_tags
    ? detail.dietary_tags
        .split(',')
        .map((s) => s.trim())
        .filter(Boolean)
    : [];

  return (
    <div
      className="atelier-modal"
      role="dialog"
      aria-modal="true"
      aria-label={tr('Gerichtsdetails', 'Dish details', 'Chi tiết món ăn')}
    >
      <div className="atelier-modal__backdrop" onClick={closeDishDetail} />
      <div className="atelier-modal__drawer">
        <button
          type="button"
          className="atelier-modal__close"
          onClick={closeDishDetail}
          aria-label={tr('Schließen', 'Close', 'Đóng chi tiết món ăn')}
        >
          <X size={19} />
        </button>

        {loading ? (
          <div style={{ padding: '2rem', display: 'flex', flexDirection: 'column', gap: '1rem' }}>
            <div className="skeleton" style={{ height: '270px', width: '100%' }} />
            <div className="skeleton" style={{ height: '32px', width: '75%' }} />
            <div className="skeleton" style={{ height: '84px', width: '100%' }} />
          </div>
        ) : error ? (
          <div style={{ padding: '3rem 2rem', textAlign: 'center' }}>
            <p style={{ color: '#ff8585', marginBottom: '1rem' }}>{error}</p>
            <button type="button" className="btn-luxury btn-luxury--outline" onClick={closeDishDetail}>
              {tr('Schließen', 'Close', 'Đóng lại')}
            </button>
          </div>
        ) : detail ? (
          <div className="atelier-modal__scroll">
            <div className="atelier-modal__hero">
              <img
                src={resolveMediaUrl(detail.image_url)}
                alt={td(detail.product_name)}
              />
              <div className="atelier-modal__hero-badges">
                {toBool(detail.is_featured) && (
                  <span className="badge-pill badge-pill--gold">
                    <Flame size={12} /> {tr('Empfehlung', 'Signature', 'Món đặc sắc')}
                  </span>
                )}
                {detail.happy_hour_percent && detail.happy_hour_percent > 0 ? (
                  <span className="badge-pill badge-pill--wine">
                    <Sparkles size={12} /> -{detail.happy_hour_percent}% Happy Hour
                  </span>
                ) : null}
              </div>
            </div>

            <div className="atelier-modal__body">
              <div style={{ fontSize: '0.75rem', fontWeight: 700, letterSpacing: '0.12em', color: 'var(--gold-300)', textTransform: 'uppercase' }}>
                {td(detail.category_name)}
              </div>

              <h2 className="font-display" style={{ fontSize: '1.9rem', marginTop: '0.35rem', lineHeight: 1.22 }}>
                {td(detail.product_name)}
              </h2>

              <div style={{ display: 'flex', alignItems: 'baseline', gap: '0.85rem', marginTop: '0.85rem', flexWrap: 'wrap' }}>
                <span className="font-mono" style={{ fontSize: '1.35rem', fontWeight: 700, color: 'var(--gold-300)' }}>
                  {formatCurrency(detail.price)}
                </span>
                {detail.original_price > detail.price && (
                  <span className="font-mono" style={{ fontSize: '0.92rem', color: 'var(--text-muted)', textDecoration: 'line-through' }}>
                    {formatCurrency(detail.original_price)}
                  </span>
                )}
                <span style={{ fontSize: '0.78rem', color: 'var(--text-muted)', marginLeft: 'auto', display: 'inline-flex', alignItems: 'center', gap: '0.32rem' }}>
                  <Clock size={13} />{' '}
                  {tr(
                    `Zubereitung ca. ${detail.prep_time_minutes || 15} Min.`,
                    `Prep ~${detail.prep_time_minutes || 15} min`,
                    `Chế biến ~${detail.prep_time_minutes || 15} phút`
                  )}{' '}
                  •{' '}
                  {maxStock > 0
                    ? tr(`${maxStock} verfügbar`, `${maxStock} available`, `Còn ${maxStock} phần`)
                    : tr('Ausverkauft', 'Sold out', 'Tạm hết món')}
                </span>
              </div>

              {tags.length > 0 && (
                <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.45rem', marginTop: '0.95rem' }}>
                  {tags.map((tag) => (
                    <span
                      key={tag}
                      style={{
                        fontSize: '0.75rem',
                        padding: '0.24rem 0.65rem',
                        borderRadius: '99px',
                        background: 'rgba(255, 248, 238, 0.05)',
                        border: '1px solid var(--border-strong)',
                        color: 'var(--text-secondary)',
                      }}
                    >
                      {td(tag)}
                    </span>
                  ))}
                </div>
              )}

              <p style={{ marginTop: '1.15rem', fontSize: '0.96rem', color: 'var(--text-secondary)', lineHeight: 1.75 }}>
                {detail.description
                  ? td(detail.description)
                  : tr(
                      'Frisch auf Bestellung aus ausgewählten Tageszutaten zubereitet.',
                      'Freshly prepared to order from selected daily ingredients.',
                      'Món ăn được đầu bếp chế biến nóng ngay khi gọi món từ nguồn nguyên liệu tươi tuyển chọn trong ngày.'
                    )}
              </p>

              {/* Taste Preferences */}
              {detail.applicable_notes && detail.applicable_notes.length > 0 && (
                <div style={{ marginTop: '1.6rem' }}>
                  <div className="field-label" style={{ marginBottom: '0.6rem' }}>
                    {tr('Zubereitungswünsche wählen', 'Preparation preferences', 'Tùy chọn khẩu vị khi chế biến')}
                  </div>
                  <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.5rem' }}>
                    {detail.applicable_notes.map((n) => {
                      const active = selectedNotes.includes(n.content);
                      return (
                        <button
                          key={n.id || n.content}
                          type="button"
                          onClick={() => toggleNote(n.content)}
                          style={{
                            display: 'inline-flex',
                            alignItems: 'center',
                            gap: '0.35rem',
                            padding: '0.46rem 0.85rem',
                            borderRadius: '99px',
                            fontSize: '0.82rem',
                            border: active
                              ? '1px solid var(--gold-300)'
                              : '1px solid var(--border-strong)',
                            background: active
                              ? 'rgba(227, 162, 74, 0.2)'
                              : 'rgba(255, 255, 255, 0.035)',
                            color: active ? 'var(--gold-200)' : 'var(--text-secondary)',
                            transition: 'all 0.2s ease',
                          }}
                        >
                          {active && <Check size={13} />}
                          {td(n.content)}
                        </button>
                      );
                    })}
                  </div>
                </div>
              )}

              <div className="field-group" style={{ marginTop: '1.25rem' }}>
                <label className="field-label" htmlFor="dish-custom-note">
                  {tr(
                    'Zusätzliche Notiz an die Küche (Allergien / Sonderwünsche)',
                    'Additional kitchen note (allergies / special requests)',
                    'Ghi chú thêm cho nhà bếp (dị ứng / yêu cầu riêng)'
                  )}
                </label>
                <input
                  id="dish-custom-note"
                  type="text"
                  maxLength={140}
                  value={customNote}
                  onChange={(e) => setCustomNote(e.target.value)}
                  placeholder={tr(
                    'z. B. ohne Pfeffer, Sauce separat, als Vorspeise servieren...',
                    'e.g. no black pepper, sauce on the side, serve first...',
                    'Ví dụ: Không rắc tiêu, để riêng sốt, mang ra đầu bữa...'
                  )}
                  className="field-input"
                />
              </div>

              {/* Dish / Drink Pairings */}
              {detail.pairings && detail.pairings.length > 0 && (
                <div style={{ marginTop: '1.85rem', paddingTop: '1.35rem', borderTop: '1px solid var(--border-subtle)' }}>
                  <div className="field-label" style={{ marginBottom: '0.8rem' }}>
                    {tr('Passende Begleitung & Getränke', 'Recommended Pairings', 'Món & đồ uống dùng kèm hợp vị')}
                  </div>
                  <div style={{ display: 'grid', gap: '0.65rem' }}>
                    {detail.pairings.map((p) => (
                      <button
                        key={p.product_id}
                        type="button"
                        onClick={() => openDishDetail(p.product_id)}
                        style={{
                          display: 'flex',
                          alignItems: 'center',
                          gap: '0.8rem',
                          padding: '0.58rem',
                          borderRadius: '12px',
                          background: 'rgba(255, 248, 238, 0.04)',
                          border: '1px solid var(--border-subtle)',
                          textAlign: 'left',
                        }}
                      >
                        <img
                          src={resolveMediaUrl(p.image_url)}
                          alt={td(p.product_name)}
                          style={{ width: '52px', height: '52px', borderRadius: '9px', objectFit: 'cover' }}
                        />
                        <div style={{ flex: 1, minWidth: 0 }}>
                          <div style={{ fontSize: '0.88rem', fontWeight: 600, color: 'var(--text-primary)', whiteSpace: 'normal', lineHeight: 1.38 }}>
                            {td(p.product_name)}
                          </div>
                          <div className="font-mono" style={{ fontSize: '0.8rem', color: 'var(--gold-300)', marginTop: '2px' }}>
                            {formatCurrency(p.price)}
                          </div>
                        </div>
                      </button>
                    ))}
                  </div>
                </div>
              )}
            </div>

            {/* Sticky Bottom Add Action */}
            <div className="atelier-modal__footer">
              <div className="qty-stepper">
                <button
                  type="button"
                  onClick={() => setQty((q) => Math.max(1, q - 1))}
                  disabled={qty <= 1}
                  aria-label={tr('Menge verringern', 'Decrease', 'Giảm số lượng')}
                >
                  <Minus size={15} />
                </button>
                <span className="font-mono">{qty}</span>
                <button
                  type="button"
                  onClick={() => setQty((q) => Math.min(Math.max(1, maxStock), q + 1))}
                  disabled={qty >= maxStock}
                  aria-label={tr('Menge erhöhen', 'Increase', 'Tăng số lượng')}
                >
                  <Plus size={15} />
                </button>
              </div>

              <button
                type="button"
                disabled={maxStock <= 0 || !detail.is_available}
                onClick={handleAdd}
                className="btn-luxury btn-luxury--gold"
                style={{ flex: 1 }}
              >
                <ShoppingBag size={16} />
                <span>
                  {maxStock <= 0
                    ? tr('Derzeit ausverkauft', 'Sold Out', 'Tạm hết món')
                    : tr(
                        `Hinzufügen • ${formatCurrency(detail.price * qty)}`,
                        `Add to Order • ${formatCurrency(detail.price * qty)}`,
                        `Thêm vào giỏ món • ${formatCurrency(detail.price * qty)}`
                      )}
                </span>
              </button>
            </div>
          </div>
        ) : null}
      </div>
    </div>
  );
}
