import React, { useCallback, useEffect, useMemo, useState } from 'react';
import { useSearchParams, Link } from 'react-router-dom';
import {
  Calendar,
  Clock,
  Users,
  MapPin,
  CheckCircle2,
  Search,
  Sparkles,
  Utensils,
  XCircle,
} from 'lucide-react';
import { useStore } from '../context/StoreContext';
import { useCart } from '../context/CartContext';
import { useToast } from '../context/ToastContext';
import { SectionHeading } from '../components/ui/SectionHeading';
import { Reveal } from '../components/ui/Reveal';
import {
  EmberParticles,
  ShinyText,
  SoftAurora,
  SpotlightCard,
  StarBorder,
} from '../components/motion/HearthMotion';
import { ApiService, formatCurrency } from '../services/api';
import type { AvailabilitySlot, ReservationRecord } from '../types/models';
import { useLanguage } from '../i18n/LanguageContext';

function getLocalIsoDate(offsetDays = 0): string {
  const d = new Date();
  d.setDate(d.getDate() + offsetDays);
  const yyyy = d.getFullYear();
  const mm = String(d.getMonth() + 1).padStart(2, '0');
  const dd = String(d.getDate()).padStart(2, '0');
  return `${yyyy}-${mm}-${dd}`;
}

export function ReservationPage() {
  const [searchParams] = useSearchParams();
  const { store, areas, lastReservationUpdateTick } = useStore();
  const {
    items,
    subtotal,
    clearCart,
    activeReservationCode,
    setActiveReservationCode,
  } = useCart();
  const { notify } = useToast();
  const { lang, tr, td, dateLocale } = useLanguage();

  const occasionRows = useMemo(
    () => [
      {
        de: 'Abendessen mit Familie & Freunden',
        en: 'Family & Friends Dinner',
        vi: 'Bữa tối gia đình & bạn bè',
      },
      {
        de: 'Romantischer Abend / Jubiläum',
        en: 'Date Night / Anniversary',
        vi: 'Hẹn hò / Kỷ niệm',
      },
      {
        de: 'Geburtstagsfeier',
        en: 'Birthday Celebration',
        vi: 'Tiệc sinh nhật',
      },
      {
        de: 'Geschäftsessen',
        en: 'Business Dinner',
        vi: 'Tiếp đón đối tác',
      },
      {
        de: 'Degustationsmenü des Küchenchefs',
        en: "Chef's Tasting Menu",
        vi: 'Thưởng thức thực đơn bếp trưởng',
      },
    ],
    []
  );

  const occasions = useMemo(() => occasionRows.map((row) => row[lang]), [occasionRows, lang]);

  const statusLabels: Record<string, { label: string; color: string }> = {
    PENDING: {
      label: tr('Wartet auf Bestätigung', 'Awaiting host confirmation', 'Đang chờ lễ tân xác nhận'),
      color: '#f5be6b',
    },
    CONFIRMED: {
      label: tr('Bestätigt & Tisch reserviert', 'Confirmed & table reserved', 'Đã xác nhận & giữ bàn'),
      color: '#7bf1be',
    },
    SEATED: {
      label: tr('Im Restaurant platziert', 'Currently dining', 'Đang dùng bữa tại nhà hàng'),
      color: '#7bf1be',
    },
    COMPLETED: {
      label: tr('Besuch abgeschlossen', 'Completed', 'Đã hoàn tất bữa ăn'),
      color: 'var(--gold-300)',
    },
    CANCELLED: {
      label: tr('Storniert', 'Cancelled', 'Đã hủy lịch hẹn'),
      color: '#ff8585',
    },
    NO_SHOW: {
      label: tr('Termin verstrichen', 'No-show / expired', 'Đã qua giờ hẹn'),
      color: '#ff8585',
    },
  };

  const [tab, setTab] = useState<'BOOK' | 'LOOKUP'>('BOOK');

  // Booking Form State
  const [date, setDate] = useState<string>(() => getLocalIsoDate(0));
  const [partySize, setPartySize] = useState<number>(2);
  const [areaId, setAreaId] = useState<number>(() => {
    const qArea = Number(searchParams.get('area') || 0);
    return Number.isFinite(qArea) && qArea > 0 ? qArea : 0;
  });
  const [selectedTime, setSelectedTime] = useState<string>(
    () => searchParams.get('time') || '19:00'
  );
  const [occasion, setOccasion] = useState<string>(
    () => searchParams.get('occasion') || occasions[0]
  );

  useEffect(() => {
    setOccasion((prev) => {
      const matched = occasionRows.find((r) => r.de === prev || r.en === prev || r.vi === prev);
      return matched ? matched[lang] : prev;
    });
  }, [lang, occasionRows]);
  const [guestName, setGuestName] = useState('');
  const [guestPhone, setGuestPhone] = useState('');
  const [guestEmail, setGuestEmail] = useState('');
  const [dietaryNotes, setDietaryNotes] = useState('');
  const [specialRequests, setSpecialRequests] = useState('');
  const [attachPreorder, setAttachPreorder] = useState<boolean>(true);
  const [errors, setErrors] = useState<Record<string, string>>({});

  // Availability & Submission State
  const [slots, setSlots] = useState<AvailabilitySlot[]>([]);
  const [loadingSlots, setLoadingSlots] = useState<boolean>(true);
  const [submitting, setSubmitting] = useState<boolean>(false);
  const [confirmedRes, setConfirmedRes] = useState<ReservationRecord | null>(null);

  // Lookup Tab State
  const [lookupCode, setLookupCode] = useState<string>(() => activeReservationCode || '');
  const [lookupPhone, setLookupPhone] = useState<string>('');
  const [lookupResult, setLookupResult] = useState<ReservationRecord | null>(null);
  const [lookingUp, setLookingUp] = useState(false);

  const loadAvailability = useCallback(async () => {
    setLoadingSlots(true);
    try {
      const res = await ApiService.getReservationAvailability({
        date,
        party_size: partySize,
        area_id: areaId > 0 ? areaId : null,
      });
      const fetchedSlots = res.slots || [];
      setSlots(fetchedSlots);
      const currentOk = fetchedSlots.find((s) => s.time === selectedTime && s.available);
      if (!currentOk) {
        const firstOpen = fetchedSlots.find((s) => s.available);
        if (firstOpen) setSelectedTime(firstOpen.time);
      }
    } catch {
      // fallback slots if offline
    } finally {
      setLoadingSlots(false);
    }
  }, [date, partySize, areaId, selectedTime]);

  useEffect(() => {
    void loadAvailability();
  }, [loadAvailability, lastReservationUpdateTick]);

  // Live refresh confirmed reservation via WebSocket
  useEffect(() => {
    const codeToRefresh = confirmedRes?.reservation_code || lookupResult?.reservation_code;
    if (!codeToRefresh || lastReservationUpdateTick === 0) return;
    ApiService.lookupReservation(codeToRefresh, guestPhone || lookupPhone)
      .then((updated) => {
        if (confirmedRes?.reservation_code === updated.reservation_code) {
          setConfirmedRes(updated);
        }
        if (lookupResult?.reservation_code === updated.reservation_code) {
          setLookupResult(updated);
        }
      })
      .catch(() => {});
  }, [lastReservationUpdateTick, confirmedRes?.reservation_code, lookupResult?.reservation_code, guestPhone, lookupPhone]);

  const quickDates = useMemo(
    () =>
      Array.from({ length: 5 }).map((_, i) => {
        const iso = getLocalIsoDate(i);
        const d = new Date(`${iso}T12:00:00`);
        const label =
          i === 0
            ? tr('Heute', 'Today', 'Hôm nay')
            : i === 1
              ? tr('Morgen', 'Tomorrow', 'Ngày mai')
              : d.toLocaleDateString(dateLocale, { weekday: 'short', day: '2-digit', month: '2-digit' });
        return { iso, label };
      }),
    [tr, dateLocale]
  );

  const selectedAreaName = useMemo(() => {
    if (!areaId) {
      return tr(
        'Beste Platzwahl durch den Empfang',
        'Best available table arranged by host',
        'Nhà hàng sắp xếp vị trí đẹp nhất'
      );
    }
    const raw = areas.find((a) => a.area_id === areaId)?.area_name;
    return raw ? td(raw) : tr('Gewählter Bereich', 'Selected area', 'Khu vực đã chọn');
  }, [areaId, areas, tr, td]);

  const validateForm = (): boolean => {
    const nextErr: Record<string, string> = {};
    if (guestName.trim().length < 2) {
      nextErr.guestName = tr(
        'Bitte geben Sie Ihren Namen ein (mind. 2 Zeichen).',
        'Please enter your full name (at least 2 characters).',
        'Vui lòng nhập họ và tên của bạn (ít nhất 2 ký tự).'
      );
    }
    if (!/^\+?[0-9() .-]{8,20}$/.test(guestPhone.trim())) {
      nextErr.guestPhone = tr(
        'Bitte geben Sie eine gültige Telefonnummer ein (8–20 Ziffern).',
        'Please enter a valid phone number (8–20 digits).',
        'Vui lòng nhập số điện thoại hợp lệ (8–20 chữ số).'
      );
    }
    if (guestEmail.trim() && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(guestEmail.trim())) {
      nextErr.guestEmail = tr(
        'Ungültige E-Mail-Adresse.',
        'Invalid email format.',
        'Địa chỉ Email chưa đúng định dạng.'
      );
    }
    if (!selectedTime) {
      nextErr.selectedTime = tr(
        'Bitte wählen Sie eine verfügbare Uhrzeit.',
        'Please select an available time slot.',
        'Vui lòng chọn một khung giờ còn bàn trống.'
      );
    }
    setErrors(nextErr);
    return Object.keys(nextErr).length === 0;
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!validateForm()) {
      notify(
        tr(
          'Bitte überprüfen Sie Ihre Reservierungsangaben',
          'Please check your reservation details',
          'Vui lòng kiểm tra lại thông tin đặt bàn'
        ),
        { kind: 'error' }
      );
      return;
    }

    setSubmitting(true);
    try {
      const res = await ApiService.createReservation({
        guest_name: guestName.trim(),
        guest_phone: guestPhone.trim(),
        guest_email: guestEmail.trim() || undefined,
        reservation_date: date,
        reservation_time: selectedTime,
        party_size: partySize,
        area_id: areaId > 0 ? areaId : null,
        occasion,
        dietary_notes: dietaryNotes.trim() || undefined,
        special_requests: specialRequests.trim() || undefined,
        items:
          attachPreorder && items.length > 0
            ? items.map((it) => ({
                product_id: it.product.product_id,
                quantity: it.quantity,
                note: it.note || undefined,
              }))
            : undefined,
      });

      setConfirmedRes(res.reservation);
      setActiveReservationCode(res.reservation_code);
      setLookupCode(res.reservation_code);
      setLookupPhone(guestPhone.trim());
      if (attachPreorder && items.length > 0) {
        clearCart();
      }
      window.scrollTo({ top: 0, behavior: 'smooth' });
      notify(
        tr(
          `Reservierung bestätigt • Code ${res.reservation_code}`,
          `Reservation submitted • Code ${res.reservation_code}`,
          `Đặt bàn thành công • Mã ${res.reservation_code}`
        ),
        {
          kind: 'success',
          description: tr(
            'Wir haben Ihren Termin erhalten und bereiten Ihren Tisch sorgfältig vor.',
            'We have received your booking and will prepare your table carefully.',
            'Nhà hàng đã ghi nhận lịch hẹn và sẽ chuẩn bị bàn chu đáo cho bạn.'
          ),
        }
      );
    } catch (err) {
      notify(
        tr('Reservierung fehlgeschlagen', 'Could not complete reservation', 'Chưa thể hoàn tất đặt bàn'),
        {
          kind: 'error',
          description:
            err instanceof Error
              ? err.message
              : tr('Bitte versuchen Sie es gleich erneut.', 'Please try again shortly.', 'Vui lòng thử lại sau ít giây.'),
        }
      );
    } finally {
      setSubmitting(false);
    }
  };

  const handleLookup = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!lookupCode.trim()) {
      notify(
        tr(
          'Bitte geben Sie Ihren Reservierungscode ein (z. B. RSV-123456)',
          'Please enter your reservation code (e.g. RSV-123456)',
          'Vui lòng nhập mã đặt bàn (ví dụ: RSV-123456)'
        ),
        { kind: 'error' }
      );
      return;
    }
    setLookingUp(true);
    try {
      const res = await ApiService.lookupReservation(lookupCode.trim(), lookupPhone.trim());
      setLookupResult(res);
    } catch (err) {
      setLookupResult(null);
      notify(
        tr('Keine Reservierung gefunden', 'Reservation not found', 'Không tìm thấy thông tin đặt bàn'),
        {
          kind: 'error',
          description:
            err instanceof Error
              ? err.message
              : tr(
                  'Bitte prüfen Sie Reservierungscode und Telefonnummer.',
                  'Please verify your reservation code and phone number.',
                  'Vui lòng kiểm tra lại mã đặt bàn và số điện thoại.'
                ),
        }
      );
    } finally {
      setLookingUp(false);
    }
  };

  const handleCancelReservation = async (target: ReservationRecord) => {
    try {
      const res = await ApiService.cancelReservation(
        target.reservation_code,
        target.guest_phone || lookupPhone
      );
      if (confirmedRes?.reservation_code === target.reservation_code) {
        setConfirmedRes(res.reservation);
      }
      if (lookupResult?.reservation_code === target.reservation_code) {
        setLookupResult(res.reservation);
      }
      notify(
        tr('Reservierung wurde storniert', 'Reservation cancelled', 'Đã hủy lịch đặt bàn thành công'),
        { kind: 'info' }
      );
      void loadAvailability();
    } catch (err) {
      notify(
        tr('Stornierung nicht möglich', 'Could not cancel reservation', 'Chưa thể hủy lịch hẹn'),
        {
          kind: 'error',
          description:
            err instanceof Error
              ? err.message
              : tr(
                  'Bitte kontaktieren Sie unser Restaurant telefonisch.',
                  'Please contact our restaurant by phone for assistance.',
                  'Vui lòng liên hệ số điện thoại nhà hàng để được hỗ trợ.'
                ),
        }
      );
    }
  };

  const renderTicketPass = (record: ReservationRecord) => {
    const st = statusLabels[record.status] || {
      label: record.status,
      color: 'var(--gold-300)',
    };
    return (
      <StarBorder block radius="24px" speedSec={8}>
        <SpotlightCard className="res-pass-card" style={{ border: 'none' }}>
          <div className="res-pass-card__seal">
            <CheckCircle2 size={30} color="#7bf1be" />
            <div>
              <span style={{ fontSize: '0.72rem', fontWeight: 700, letterSpacing: '0.14em', color: 'var(--gold-300)', textTransform: 'uppercase' }}>
                <ShinyText speedSec={5.2}>
                  {tr('Reservierungsbestätigung', 'Reservation Pass', 'Phiếu xác nhận đặt bàn')} • {store.store_name}
                </ShinyText>
              </span>
              <h2 className="font-display" style={{ fontSize: '1.9rem', lineHeight: 1.15, marginTop: '2px' }}>
                {record.reservation_code}
              </h2>
            </div>
          </div>

        <div
          style={{
            marginTop: '1.05rem',
            padding: '0.68rem 0.95rem',
            borderRadius: '10px',
            background: 'rgba(255, 248, 238, 0.05)',
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
            fontSize: '0.88rem',
          }}
        >
          <span>{tr('Status:', 'Status:', 'Tình trạng lịch hẹn:')}</span>
          <strong style={{ color: st.color }}>{st.label}</strong>
        </div>

        <div className="res-pass-card__grid">
          <div>
            <span>{tr('GAST', 'GUEST', 'NGƯỜI ĐẶT BÀN')}</span>
            <strong>{record.guest_name}</strong>
            <small>{record.guest_phone}</small>
          </div>
          <div>
            <span>{tr('DATUM & UHRZEIT', 'DATE & TIME', 'THỜI GIAN DÙNG BỮA')}</span>
            <strong>
              {record.reservation_time} • {record.reservation_date}
            </strong>
            <small>
              {record.party_size} {tr('Gäste', 'guests', 'khách')}
            </small>
          </div>
          <div>
            <span>{tr('BEREICH / TISCH', 'AREA / TABLE', 'KHU VỰC / BÀN PHỤC VỤ')}</span>
            <strong>
              {record.table_name
                ? `${td(record.table_name)} (${td(record.area_name) || tr('Reserviert', 'Assigned', 'Đã xếp bàn')})`
                : td(record.area_name) ||
                  tr('Empfang wählt den passenden Tisch', 'Host assigning best table', 'Lễ tân đang sắp xếp bàn phù hợp')}
            </strong>
          </div>
          {record.occasion && (
            <div>
              <span>{tr('ANLASS', 'OCCASION', 'DỊP DÙNG BỮA')}</span>
              <strong>{record.occasion}</strong>
            </div>
          )}
        </div>

        {record.items && record.items.length > 0 && (
          <div style={{ marginTop: '1.2rem', paddingTop: '1.05rem', borderTop: '1px dashed var(--gold-border)' }}>
            <div style={{ fontSize: '0.75rem', fontWeight: 700, letterSpacing: '0.1em', color: 'var(--gold-300)', marginBottom: '0.55rem', textTransform: 'uppercase' }}>
              {tr(
                `Vorbestellte Speisen (${record.items.length})`,
                `Pre-ordered Dishes (${record.items.length})`,
                `Món đặt chuẩn bị trước (${record.items.length} món)`
              )}
            </div>
            {record.items.map((it, idx) => (
              <div
                key={idx}
                style={{
                  display: 'flex',
                  justifyContent: 'space-between',
                  fontSize: '0.86rem',
                  paddingBlock: '0.28rem',
                  color: 'var(--text-secondary)',
                }}
              >
                <span>
                  {Number(it.quantity)}x {td(it.product_name)}
                </span>
                <span className="font-mono">
                  {formatCurrency(Number(it.unit_price) * Number(it.quantity))}
                </span>
              </div>
            ))}
          </div>
        )}

        <div style={{ marginTop: '1.45rem', display: 'flex', flexWrap: 'wrap', gap: '0.75rem' }}>
          {(record.status === 'PENDING' || record.status === 'CONFIRMED') && (
            <button
              type="button"
              onClick={() => handleCancelReservation(record)}
              className="btn-luxury btn-luxury--outline"
              style={{ fontSize: '0.8rem', padding: '0.64rem 1.15rem', borderColor: 'rgba(226, 85, 85, 0.5)', color: '#ff8f8f' }}
            >
              <XCircle size={15} /> {tr('Reservierung stornieren', 'Cancel Reservation', 'Hủy lịch hẹn này')}
            </button>
          )}
          <button
            type="button"
            onClick={() => setConfirmedRes(null)}
            className="btn-luxury btn-luxury--gold"
            style={{ fontSize: '0.8rem', padding: '0.64rem 1.25rem' }}
          >
            {tr('Weitere Reservierung anlegen', 'Book Another Table', 'Đặt thêm lịch hẹn mới')}
          </button>
        </div>
        </SpotlightCard>
      </StarBorder>
    );
  };

  return (
    <div style={{ paddingBottom: '5rem' }}>
      {/* Warm Ambient Banner with Soft Hearth Aurora & Gentle Embers */}
      <section className="page-ambient-banner" style={{ marginBottom: '2.5rem' }}>
        <SoftAurora intensity={0.56} />
        <EmberParticles count={14} />
        <div className="container" style={{ position: 'relative', zIndex: 2 }}>
          <div style={{ display: 'flex', flexWrap: 'wrap', alignItems: 'flex-end', justifyContent: 'space-between', gap: '1.5rem' }}>
            <SectionHeading
              as="h1"
              eyebrow={tr(
                'Online-Reservierung • Kostenfreie Tischbuchung',
                'Online Reservation • Complimentary Booking',
                'Đặt bàn trực tuyến • Giữ chỗ miễn phí'
              )}
              titleLines={
                lang === 'de'
                  ? ['Reservieren Sie Ihren\u00A0Tisch', 'für einen genussvollen\u00A0Abend']
                  : lang === 'en'
                    ? ['Reserve Your Inviting\u00A0Table', 'for a Memorable\u00A0Evening']
                    : ['Đặt Trước Góc\u00A0Bàn Ấm\u00A0Cúng', 'Cho Bữa\u00A0Tối Trọn\u00A0Vẹn']
              }
              subtitle={tr(
                'Wählen Sie Datum, freie Uhrzeit und Ihren Wunschbereich — unser Empfangsteam bestätigt umgehend und bereitet Ihren Tisch vor.',
                'Select your date, available time slot, and preferred dining area — our host team receives your booking in real time.',
                'Chọn ngày, khung giờ còn trống và khu vực yêu thích — lễ tân nhà hàng sẽ tiếp nhận ngay và chuẩn bị bàn đón tiếp bạn.'
              )}
            />

            <div className="res-mode-tabs">
              <button
                type="button"
                onClick={() => setTab('BOOK')}
                className={tab === 'BOOK' ? 'is-active' : ''}
              >
                <Calendar size={15} /> {tr('Tisch buchen', 'New Booking', 'Đặt bàn mới')}
              </button>
              <button
                type="button"
                onClick={() => setTab('LOOKUP')}
                className={tab === 'LOOKUP' ? 'is-active' : ''}
              >
                <Search size={15} /> {tr('Buchung prüfen', 'Lookup Booking', 'Tra cứu lịch đã đặt')}
              </button>
            </div>
          </div>
        </div>
      </section>

      <div className="container">
        {tab === 'LOOKUP' ? (
          <div className="container--narrow" style={{ marginInline: 'auto' }}>
            <SpotlightCard
              style={{
                padding: '1.85rem',
                borderRadius: 'var(--radius-lg)',
                background: 'linear-gradient(165deg, var(--bg-obsidian-elevated), var(--bg-obsidian-card))',
                border: '1px solid var(--gold-border)',
                boxShadow: 'var(--shadow-card)',
              }}
            >
              <form
                onSubmit={handleLookup}
                style={{
                  display: 'grid',
                  gap: '1.1rem',
                }}
              >
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(220px, 1fr))', gap: '1rem' }}>
                <div className="field-group">
                  <label className="field-label" htmlFor="lookup-code">
                    {tr('Reservierungscode (RSV-XXXXXX) *', 'Reservation Code (RSV-XXXXXX) *', 'Mã đặt bàn (RSV-XXXXXX) *')}
                  </label>
                  <input
                    id="lookup-code"
                    type="text"
                    value={lookupCode}
                    onChange={(e) => setLookupCode(e.target.value.toUpperCase())}
                    placeholder={tr('z. B. RSV-842910', 'e.g. RSV-842910', 'Ví dụ: RSV-842910')}
                    className="field-input font-mono"
                  />
                </div>
                <div className="field-group">
                  <label className="field-label" htmlFor="lookup-phone">
                    {tr('Hinterlegte Telefonnummer', 'Registered Phone Number', 'Số điện thoại đã đăng ký')}
                  </label>
                  <input
                    id="lookup-phone"
                    type="tel"
                    value={lookupPhone}
                    onChange={(e) => setLookupPhone(e.target.value)}
                    placeholder={tr('Telefonnummer eingeben', 'Enter phone number', 'Nhập SĐT khi tra cứu trên thiết bị khác')}
                    className="field-input"
                  />
                </div>
              </div>
              <button
                type="submit"
                disabled={lookingUp}
                className="btn-luxury btn-luxury--gold"
                style={{ justifySelf: 'start' }}
              >
                {lookingUp && <span className="spinner" />}
                <span>{tr('Reservierung abrufen', 'Find Reservation', 'Xem thông tin lịch hẹn')}</span>
              </button>
              </form>
            </SpotlightCard>

            {lookupResult && (
              <div style={{ marginTop: '1.75rem' }}>{renderTicketPass(lookupResult)}</div>
            )}
          </div>
        ) : confirmedRes ? (
          <div className="container--narrow" style={{ marginInline: 'auto' }}>
            {renderTicketPass(confirmedRes)}
          </div>
        ) : (
          <form onSubmit={handleSubmit} className="res-booking-layout" noValidate>
            {/* LEFT: 3-Step Interactive Configurator */}
            <div className="res-steps-col">
              {/* STEP 1: Date & Guests */}
              <Reveal>
                <SpotlightCard className="res-step-box">
                  <div className="res-step-box__header">
                    <span className="res-step-num font-mono">01</span>
                    <div>
                      <h2 className="font-display">
                        {tr('Datum & Gästeanzahl\u00A0wählen', 'Choose Date & Party\u00A0Size', 'Chọn Ngày & Số Khách Đi Cùng')}
                      </h2>
                      <p>
                        {tr(
                          'Das System prüft automatisch freie Zeitfenster passend zu Ihrer Gruppengröße.',
                          'Available time slots automatically update to fit your party size.',
                          'Hệ thống tự động kiểm tra những khung giờ còn bàn phù hợp với số khách.'
                        )}
                      </p>
                    </div>
                  </div>

                  <div className="quick-dates-row">
                    {quickDates.map((qd) => (
                      <button
                        key={qd.iso}
                        type="button"
                        onClick={() => setDate(qd.iso)}
                        className={`quick-chip ${date === qd.iso ? 'is-active' : ''}`}
                      >
                        {qd.label}
                      </button>
                    ))}
                    <input
                      type="date"
                      min={getLocalIsoDate(0)}
                      value={date}
                      onChange={(e) => setDate(e.target.value)}
                      aria-label={tr('Anderes Datum wählen', 'Pick another date', 'Chọn ngày khác')}
                      className="field-input font-mono"
                      style={{ width: 'auto', padding: '0.5rem 0.9rem', fontSize: '0.84rem' }}
                    />
                  </div>

                  <div className="field-label" style={{ marginTop: '1.35rem', marginBottom: '0.55rem' }}>
                    {tr(
                      `Anzahl der Gäste (${partySize} Gäste)`,
                      `Party Size (${partySize} guests)`,
                      `Số lượng khách (${partySize} khách)`
                    )}
                  </div>
                  <div className="guest-count-row">
                    {[1, 2, 3, 4, 5, 6, 8, 10, 12].map((num) => (
                      <button
                        key={num}
                        type="button"
                        onClick={() => setPartySize(num)}
                        className={`guest-pill font-mono ${partySize === num ? 'is-active' : ''}`}
                      >
                        {num}
                      </button>
                    ))}
                  </div>
                </SpotlightCard>
              </Reveal>

              {/* STEP 2: Dining Area & Time Slot */}
              <Reveal delayMs={90}>
                <SpotlightCard className="res-step-box">
                  <div className="res-step-box__header">
                    <span className="res-step-num font-mono">02</span>
                    <div>
                      <h2 className="font-display">
                        {tr('Wunschbereich & Uhrzeit', 'Select Dining Area & Time', 'Chọn Khu Vực Ngồi & Giờ Hẹn')}
                      </h2>
                      <p>
                        {tr(
                          'Ihr gewählter Bereich wird direkt an den Empfang im Verwaltungsportal übermittelt.',
                          'Your chosen area syncs automatically with our reception desk.',
                          'Các khung giờ hiển thị sáng đều đang còn bàn sẵn sàng đón tiếp.'
                        )}
                      </p>
                    </div>
                  </div>

                  <div className="field-label" style={{ marginBottom: '0.55rem' }}>
                    {tr('Bevorzugter Bereich', 'Preferred Dining Area', 'Khu vực bạn muốn ngồi')}
                  </div>
                  <div className="area-select-grid">
                    <button
                      type="button"
                      onClick={() => setAreaId(0)}
                      className={`area-choice ${areaId === 0 ? 'is-active' : ''}`}
                    >
                      <strong>
                        {tr('Beste Platzwahl durch Empfang', 'Best Table Chosen by Host', 'Để lễ tân chọn vị trí đẹp nhất')}
                      </strong>
                      <span>
                        {tr('Komfortabler, ruhiger Tisch', 'Priority for comfortable seating', 'Ưu tiên bàn thoáng đãng, thoải mái')}
                      </span>
                    </button>
                    {areas.map((a) => (
                      <button
                        key={a.area_id}
                        type="button"
                        onClick={() => setAreaId(a.area_id)}
                        className={`area-choice ${areaId === a.area_id ? 'is-active' : ''}`}
                      >
                        <strong>{td(a.area_name)}</strong>
                        <span>
                          {a.ambiance_tag
                            ? td(a.ambiance_tag)
                            : a.description
                              ? td(a.description)
                              : tr('Gemütliches Ambiente', 'Warm, inviting atmosphere', 'Không gian ấm cúng, dễ chịu')}
                        </span>
                      </button>
                    ))}
                  </div>

                  <div className="field-label" style={{ marginTop: '1.4rem', marginBottom: '0.65rem' }}>
                    {tr('Ankunftszeit', 'Arrival Time', 'Khung giờ đến dùng bữa')}{' '}
                    {loadingSlots
                      ? tr('(Freie Tische werden geprüft...)', '(Checking availability...)', '(Đang cập nhật bàn trống...)')
                      : ''}
                  </div>
                  <div className="time-slots-grid">
                    {slots.map((slot) => {
                      const active = selectedTime === slot.time;
                      return (
                        <button
                          key={slot.time}
                          type="button"
                          disabled={!slot.available}
                          onClick={() => setSelectedTime(slot.time)}
                          className={`time-slot-btn font-mono ${active ? 'is-active' : ''}`}
                        >
                          <span className="time-slot-btn__time">{slot.time}</span>
                          <span className="time-slot-btn__sub">
                            {!slot.available
                              ? slot.is_past
                                ? tr('Vorbei', 'Past', 'Đã qua')
                                : tr('Belegt', 'Full', 'Kín bàn')
                              : td(slot.period_label)}
                          </span>
                        </button>
                      );
                    })}
                  </div>
                  {errors.selectedTime && (
                    <p className="field-error" style={{ marginTop: '0.5rem' }}>
                      {errors.selectedTime}
                    </p>
                  )}
                </SpotlightCard>
              </Reveal>

              {/* STEP 3: Guest Details & Special Requests */}
              <Reveal delayMs={160}>
                <SpotlightCard className="res-step-box">
                  <div className="res-step-box__header">
                    <span className="res-step-num font-mono">03</span>
                    <div>
                      <h2 className="font-display">
                        {tr('Kontaktdaten & Sonderwünsche', 'Contact Details & Special Requests', 'Thông Tin Liên Hệ & Yêu Cầu Thêm')}
                      </h2>
                      <p>
                        {tr(
                          'Damit unser Team Ihre Reservierung bestätigen und Ihren Tisch vorbereiten kann.',
                          'So our team can confirm your booking and tailor your table setup.',
                          'Để nhà hàng tiện liên hệ xác nhận và chuẩn bị bàn đúng ý bạn.'
                        )}
                      </p>
                    </div>
                  </div>

                  <div className="res-fields-grid">
                    <div className="field-group">
                      <label className="field-label" htmlFor="res-name">
                        {tr('Vollständiger Name *', 'Full Name *', 'Họ và tên người đặt *')}
                      </label>
                      <input
                        id="res-name"
                        type="text"
                        value={guestName}
                        onChange={(e) => setGuestName(e.target.value)}
                        placeholder={tr('z. B. Lukas Weber', 'e.g. Lukas Weber', 'Ví dụ: Anh Minh Quân / Chị Lan Anh')}
                        className={`field-input ${errors.guestName ? 'field-input--error' : ''}`}
                      />
                      {errors.guestName && <span className="field-error">{errors.guestName}</span>}
                    </div>

                    <div className="field-group">
                      <label className="field-label" htmlFor="res-phone">
                        {tr('Telefonnummer *', 'Phone Number *', 'Số điện thoại liên hệ *')}
                      </label>
                      <input
                        id="res-phone"
                        type="tel"
                        value={guestPhone}
                        onChange={(e) => setGuestPhone(e.target.value)}
                        placeholder="+49 170 1234567"
                        className={`field-input ${errors.guestPhone ? 'field-input--error' : ''}`}
                      />
                      {errors.guestPhone && <span className="field-error">{errors.guestPhone}</span>}
                    </div>

                    <div className="field-group" style={{ gridColumn: '1 / -1' }}>
                      <label className="field-label" htmlFor="res-email">
                        {tr('E-Mail-Adresse (optional)', 'Email Address (Optional)', 'Địa chỉ Email (Không bắt buộc)')}
                      </label>
                      <input
                        id="res-email"
                        type="email"
                        value={guestEmail}
                        onChange={(e) => setGuestEmail(e.target.value)}
                        placeholder="gast@email.de"
                        className={`field-input ${errors.guestEmail ? 'field-input--error' : ''}`}
                      />
                      {errors.guestEmail && <span className="field-error">{errors.guestEmail}</span>}
                    </div>
                  </div>

                  <div className="field-label" style={{ marginTop: '1.25rem', marginBottom: '0.55rem' }}>
                    {tr('Anlass Ihres Besuchs', 'Dining Occasion', 'Dịp dùng bữa')}
                  </div>
                  <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.5rem' }}>
                    {occasions.map((occ) => (
                      <button
                        key={occ}
                        type="button"
                        onClick={() => setOccasion(occ)}
                        className={`quick-chip ${occasion === occ ? 'is-active' : ''}`}
                      >
                        {occ}
                      </button>
                    ))}
                  </div>

                  <div className="field-group" style={{ marginTop: '1.2rem' }}>
                    <label className="field-label" htmlFor="res-dietary">
                      {tr('Ernährungshinweise / Allergien', 'Dietary Preferences / Allergies', 'Lưu ý khẩu vị / dị ứng thực phẩm')}
                    </label>
                    <input
                      id="res-dietary"
                      type="text"
                      value={dietaryNotes}
                      onChange={(e) => setDietaryNotes(e.target.value)}
                      placeholder={tr(
                        'z. B. mild, keine Erdnüsse, laktosefrei...',
                        'e.g. mild spice, peanut allergy, children attending...',
                        'Ví dụ: Không ăn cay, dị ứng đậu phộng, có trẻ nhỏ đi cùng...'
                      )}
                      className="field-input"
                    />
                  </div>

                  <div className="field-group" style={{ marginTop: '1rem' }}>
                    <label className="field-label" htmlFor="res-notes">
                      {tr(
                        'Weitere Wünsche (Kinderstuhl, Fensterplatz, Geburtstagsdekoration...)',
                        'Special Requests (high chair, window table, birthday setup...)',
                        'Ghi chú thêm (ghế trẻ em, bàn gần cửa sổ, trang trí sinh nhật...)'
                      )}
                    </label>
                    <textarea
                      id="res-notes"
                      rows={3}
                      value={specialRequests}
                      onChange={(e) => setSpecialRequests(e.target.value)}
                      placeholder={tr(
                        'Ihre Nachricht an unser Empfangsteam...',
                        'Share any note so we can prepare ahead for you...',
                        'Nhập lời nhắn để nhà hàng chuẩn bị trước cho bạn...'
                      )}
                      className="field-input"
                    />
                  </div>
                </SpotlightCard>
              </Reveal>
            </div>

            {/* RIGHT: Sticky Summary Card */}
            <aside className="res-summary-col">
              <StarBorder block radius="24px" speedSec={7.5}>
                <SpotlightCard className="res-invitation-card" style={{ border: 'none' }}>
                  <div style={{ fontSize: '0.72rem', fontWeight: 700, letterSpacing: '0.14em', color: 'var(--gold-300)', textTransform: 'uppercase' }}>
                    <ShinyText speedSec={5.4}>
                      {tr('Ihre Reservierungsübersicht', 'Your Booking Summary', 'Thông tin đặt bàn của bạn')}
                    </ShinyText>
                  </div>
                <h3 className="font-display" style={{ fontSize: '1.82rem', marginTop: '0.32rem' }}>
                  {store.store_name}
                </h3>
                <p style={{ fontSize: '0.84rem', color: 'var(--text-muted)', marginTop: '0.2rem' }}>
                  {td(store.address)}
                </p>

                <div className="res-invitation-card__rows">
                  <div>
                    <Calendar size={15} color="var(--gold-300)" />
                    <span>{tr('Datum:', 'Date:', 'Ngày hẹn:')}</span>
                    <strong className="font-mono">{date}</strong>
                  </div>
                  <div>
                    <Clock size={15} color="var(--gold-300)" />
                    <span>{tr('Uhrzeit:', 'Time:', 'Giờ đến:')}</span>
                    <strong className="font-mono">{selectedTime || '--:--'}</strong>
                  </div>
                  <div>
                    <Users size={15} color="var(--gold-300)" />
                    <span>{tr('Gäste:', 'Guests:', 'Số khách:')}</span>
                    <strong>
                      {partySize} {tr('Gäste', 'guests', 'khách')}
                    </strong>
                  </div>
                  <div>
                    <MapPin size={15} color="var(--gold-300)" />
                    <span>{tr('Bereich:', 'Area:', 'Khu vực:')}</span>
                    <strong>{selectedAreaName}</strong>
                  </div>
                  <div>
                    <Sparkles size={15} color="var(--gold-300)" />
                    <span>{tr('Anlass:', 'Occasion:', 'Dịp:')}</span>
                    <strong>{occasion}</strong>
                  </div>
                </div>

                {/* Optional Pre-ordered Dishes from Cart */}
                {items.length > 0 ? (
                  <div
                    style={{
                      marginTop: '1.2rem',
                      padding: '0.92rem',
                      borderRadius: '12px',
                      background: 'rgba(227, 162, 74, 0.1)',
                      border: '1px solid var(--gold-border)',
                    }}
                  >
                    <label style={{ display: 'flex', alignItems: 'center', gap: '0.55rem', fontSize: '0.84rem', fontWeight: 600, cursor: 'pointer' }}>
                      <input
                        type="checkbox"
                        checked={attachPreorder}
                        onChange={(e) => setAttachPreorder(e.target.checked)}
                      />
                      <span>
                        {tr(
                          `${items.length} ausgewählte Gerichte vorbestellen`,
                          `Pre-order ${items.length} dishes in tray`,
                          `Đặt chuẩn bị trước ${items.length} món trong giỏ`
                        )}
                      </span>
                    </label>
                    {attachPreorder && (
                      <div className="font-mono" style={{ fontSize: '0.78rem', color: 'var(--gold-300)', marginTop: '0.38rem' }}>
                        {tr('Vorbestellung Zwischensumme:', 'Pre-order subtotal:', 'Tạm tính món đặt trước:')}{' '}
                        {formatCurrency(subtotal)}
                      </div>
                    )}
                  </div>
                ) : (
                  <Link
                    to="/menu"
                    style={{
                      marginTop: '1.15rem',
                      display: 'inline-flex',
                      alignItems: 'center',
                      gap: '0.45rem',
                      fontSize: '0.83rem',
                      fontWeight: 600,
                      color: 'var(--gold-300)',
                    }}
                  >
                    <Utensils size={14} />{' '}
                    {tr(
                      'Speisen vorab auswählen? Zur Speisekarte →',
                      'Want to pre-select dishes? View Menu →',
                      'Muốn chọn sẵn món ăn trước? Xem thực đơn →'
                    )}
                  </Link>
                )}

                <button
                  type="submit"
                  disabled={submitting}
                  className="btn-luxury btn-luxury--gold"
                  style={{ width: '100%', marginTop: '1.5rem' }}
                >
                  {submitting && <span className="spinner" />}
                  <span>{tr('Tisch verbindlich reservieren', 'Confirm Reservation', 'Xác nhận đặt bàn')}</span>
                </button>

                  <p style={{ fontSize: '0.76rem', color: 'var(--text-muted)', textAlign: 'center', marginTop: '0.85rem', lineHeight: 1.55 }}>
                    {tr(
                      'Die Reservierung ist kostenfrei. Wir halten Ihren Tisch bis zu 20 Minuten nach der vereinbarten Uhrzeit frei.',
                      'Table booking is complimentary. Your table is held for up to 20 minutes past your reserved time.',
                      'Đặt bàn hoàn toàn miễn phí. Nhà hàng xin phép giữ bàn tối đa 20 phút kể từ giờ hẹn.'
                    )}
                  </p>
                </SpotlightCard>
              </StarBorder>
            </aside>
          </form>
        )}
      </div>

      <style>{`
        .res-mode-tabs {
          display: inline-flex;
          padding: 0.32rem;
          border-radius: 99px;
          background: rgba(255, 248, 238, 0.05);
          border: 1px solid var(--border-strong);
          gap: 0.35rem;
        }
        .res-mode-tabs button {
          display: inline-flex;
          align-items: center;
          gap: 0.45rem;
          padding: 0.58rem 1.15rem;
          border-radius: 99px;
          font-size: 0.82rem;
          font-weight: 600;
          color: var(--text-secondary);
          transition: all 0.22s ease;
        }
        .res-mode-tabs button.is-active {
          background: linear-gradient(135deg, var(--gold-200), var(--gold-400));
          color: #1c120c;
        }
        .res-booking-layout {
          display: grid;
          grid-template-columns: 1.35fr 0.75fr;
          gap: 2.25rem;
          align-items: start;
        }
        .res-steps-col {
          display: flex;
          flex-direction: column;
          gap: 1.75rem;
        }
        .res-step-box {
          padding: clamp(1.4rem, 3vw, 2.1rem);
          border-radius: var(--radius-lg);
          background: linear-gradient(165deg, var(--bg-obsidian-elevated) 0%, var(--bg-obsidian-card) 100%);
          border: 1px solid var(--gold-border);
          box-shadow: var(--shadow-card);
        }
        .res-step-box__header {
          display: flex;
          align-items: flex-start;
          gap: 1rem;
          margin-bottom: 1.4rem;
        }
        .res-step-num {
          width: 36px;
          height: 36px;
          border-radius: 50%;
          border: 1px solid var(--gold-border-strong);
          background: rgba(227, 162, 74, 0.12);
          color: var(--gold-200);
          font-size: 0.8rem;
          display: grid;
          place-items: center;
          flex-shrink: 0;
        }
        .res-step-box__header h2 {
          font-size: 1.52rem;
          line-height: 1.24;
        }
        .res-step-box__header p {
          font-size: 0.86rem;
          color: var(--text-muted);
          margin-top: 0.24rem;
        }
        .quick-dates-row {
          display: flex;
          flex-wrap: wrap;
          gap: 0.55rem;
          align-items: center;
        }
        .quick-chip {
          padding: 0.52rem 0.98rem;
          border-radius: 99px;
          font-size: 0.83rem;
          border: 1px solid var(--border-strong);
          background: rgba(255, 248, 238, 0.035);
          color: var(--text-secondary);
          transition: all 0.2s ease;
        }
        .quick-chip.is-active {
          border-color: var(--gold-300);
          background: rgba(227, 162, 74, 0.2);
          color: var(--gold-200);
          font-weight: 600;
        }
        .guest-count-row {
          display: flex;
          flex-wrap: wrap;
          gap: 0.5rem;
        }
        .guest-pill {
          width: 44px;
          height: 44px;
          border-radius: 50%;
          border: 1px solid var(--border-strong);
          background: rgba(255, 248, 238, 0.035);
          font-size: 0.88rem;
          display: grid;
          place-items: center;
          transition: all 0.2s ease;
        }
        .guest-pill.is-active {
          background: linear-gradient(135deg, var(--gold-200), var(--gold-400));
          border-color: var(--gold-300);
          color: #1c120c;
          font-weight: 700;
        }
        .area-select-grid {
          display: grid;
          grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
          gap: 0.75rem;
        }
        .area-choice {
          text-align: left;
          padding: 0.92rem 1.05rem;
          border-radius: 14px;
          border: 1px solid var(--border-strong);
          background: rgba(255, 248, 238, 0.03);
          display: flex;
          flex-direction: column;
          gap: 0.26rem;
          transition: all 0.25s ease;
        }
        .area-choice strong {
          font-size: 0.92rem;
          color: var(--text-primary);
        }
        .area-choice span {
          font-size: 0.78rem;
          color: var(--text-muted);
          line-height: 1.48;
        }
        .area-choice.is-active {
          border-color: var(--gold-300);
          background: rgba(227, 162, 74, 0.16);
        }
        .time-slots-grid {
          display: grid;
          grid-template-columns: repeat(auto-fill, minmax(100px, 1fr));
          gap: 0.6rem;
        }
        .time-slot-btn {
          padding: 0.68rem 0.5rem;
          border-radius: 12px;
          border: 1px solid var(--border-strong);
          background: rgba(255, 248, 238, 0.035);
          display: flex;
          flex-direction: column;
          align-items: center;
          gap: 0.16rem;
          transition: all 0.2s ease;
        }
        .time-slot-btn__time {
          font-size: 0.94rem;
          font-weight: 700;
        }
        .time-slot-btn__sub {
          font-size: 0.68rem;
          font-weight: 500;
          color: var(--text-muted);
        }
        .time-slot-btn.is-active {
          background: linear-gradient(135deg, var(--gold-200), var(--gold-400));
          border-color: var(--gold-300);
          color: #1c120c;
        }
        .time-slot-btn.is-active .time-slot-btn__sub {
          color: #3a2619;
        }
        .time-slot-btn:disabled {
          opacity: 0.32;
          cursor: not-allowed;
          text-decoration: line-through;
        }
        .res-fields-grid {
          display: grid;
          grid-template-columns: 1fr 1fr;
          gap: 1rem;
        }
        .res-summary-col {
          position: sticky;
          top: calc(var(--header-h) + 1.5rem);
        }
        .res-invitation-card {
          padding: 1.85rem;
          border-radius: var(--radius-lg);
          background:
            radial-gradient(circle at 90% 10%, rgba(227, 162, 74, 0.16), transparent 50%),
            linear-gradient(165deg, #2d2019 0%, #1c140f 100%);
          border: 1px solid var(--gold-border-strong);
          box-shadow: var(--shadow-luxury);
        }
        .res-invitation-card__rows {
          margin-top: 1.4rem;
          padding-top: 1.1rem;
          border-top: 1px solid var(--border-subtle);
          display: grid;
          gap: 0.85rem;
        }
        .res-invitation-card__rows > div {
          display: flex;
          align-items: center;
          gap: 0.6rem;
          font-size: 0.88rem;
        }
        .res-invitation-card__rows span {
          color: var(--text-muted);
        }
        .res-invitation-card__rows strong {
          margin-left: auto;
          text-align: right;
          color: var(--text-primary);
        }
        .res-pass-card {
          padding: clamp(1.6rem, 4vw, 2.5rem);
          border-radius: var(--radius-lg);
          background: linear-gradient(160deg, #2b1f18 0%, #1a120e 100%);
          border: 1px solid var(--gold-border-strong);
          box-shadow: var(--shadow-luxury);
        }
        .res-pass-card__seal {
          display: flex;
          align-items: center;
          gap: 1rem;
        }
        .res-pass-card__grid {
          margin-top: 1.35rem;
          display: grid;
          grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
          gap: 1.1rem;
        }
        .res-pass-card__grid > div {
          padding: 0.92rem 1.05rem;
          border-radius: 12px;
          background: rgba(255, 248, 238, 0.04);
          border: 1px solid var(--border-subtle);
          display: flex;
          flex-direction: column;
          gap: 0.22rem;
        }
        .res-pass-card__grid span {
          font-size: 0.7rem;
          font-weight: 700;
          letter-spacing: 0.12em;
          color: var(--gold-300);
        }
        .res-pass-card__grid small {
          color: var(--text-muted);
          font-size: 0.82rem;
        }

        @media (max-width: 980px) {
          .res-booking-layout {
            grid-template-columns: 1fr;
          }
          .res-summary-col {
            position: static;
          }
        }
        @media (max-width: 600px) {
          .res-fields-grid {
            grid-template-columns: 1fr;
          }
        }
      `}</style>
    </div>
  );
}
