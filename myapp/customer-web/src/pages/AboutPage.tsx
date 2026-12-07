import { ArrowUpRight, Award, Flame, Leaf, Wine } from 'lucide-react';
import { useStore } from '../context/StoreContext';
import { SectionHeading } from '../components/ui/SectionHeading';
import { ParallaxImage, Reveal } from '../components/ui/Reveal';
import { MagneticButton } from '../components/ui/MagneticButton';

const TIMELINE = [
  {
    year: '2018',
    title: 'Khởi nguồn từ xưởng bếp lửa nhỏ tại Bến Nghé',
    desc: 'Bếp trưởng Trần Minh Khôi trở về sau 9 năm tu nghiệp tại Paris và Kyoto với khát vọng tạo nên một gian bếp nướng lửa than thủ công tôn vinh nông sản Việt.',
  },
  {
    year: '2021',
    title: 'Ra mắt Phòng Ủ Khô (Dry-Aging Vault) & Hầm Rượu Bordeaux',
    desc: 'Hoàn thiện quy trình ủ khô 28 ngày cho thịt bò Wagyu và vịt Pháp kết hợp tiêu rừng Tây Bắc, đồng thời mở rộng bộ sưu tập hơn 400 nhãn rượu vang cổ điển.',
  },
  {
    year: '2024',
    title: 'Vinh danh Điểm Đến Fine Dining Đương Đại Xuất Sắc',
    desc: 'Không gian kiến trúc Chiaroscuro và thực đơn Tasting Menu theo mùa trở thành điểm hẹn quen thuộc của giới mộ điệu ẩm thực và nghệ thuật tại Sài Gòn.',
  },
  {
    year: '2026',
    title: 'Trải nghiệm Ẩm Thực Kết Nối Toàn Diện',
    desc: 'Nâng cấp không gian Sân Vườn Thượng Uyển và hệ thống Quản gia đặt bàn trực tuyến cá nhân hóa từng khẩu vị của thực khách.',
  },
];

const CHEF_TEAM = [
  {
    name: 'Trần Minh Khôi',
    role: 'Executive Chef & Founder',
    specialty: 'Nghệ thuật Lửa than Binchotan & Ủ khô Dry-Aged',
    bio: 'Từng làm việc tại các gian bếp 2 sao Michelin tại Lyon và Tokyo, Chef Khôi theo đuổi sự cân bằng tuyệt đối giữa nhiệt độ than hồng và vị ngọt tự nhiên của nguyên liệu.',
    image:
      'https://images.unsplash.com/photo-1583394293214-28ded15ee548?auto=format&fit=crop&w=900&q=85',
  },
  {
    name: 'Claire Hồng Nhung',
    role: 'Head Sommelier & Beverage Director',
    specialty: 'Rượu vang Grand Cru & Cocktail Ủ khói gỗ sồi',
    bio: 'Chứng nhận Advanced Sommelier quốc tế, người đứng sau các cặp kết hợp vang Bordeaux và dòng cocktail khói quế Trà My đặc trưng của nhà hàng.',
    image:
      'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=900&q=85',
  },
  {
    name: 'Lê Hoàng Nam',
    role: 'Executive Pastry Chef',
    specialty: 'Cacao Đơn nguồn Đắk Lắk & Thảo mộc Nhiệt đới',
    bio: 'Biến những nguyên liệu quen thuộc như lá dứa, xoài Hòa Lộc và hạt cacao lên men thành những tác phẩm điêu khắc tráng miệng trình diễn ngay tại bàn.',
    image:
      'https://images.unsplash.com/photo-1577219491135-ce391730fb2c?auto=format&fit=crop&w=900&q=85',
  },
];

export function AboutPage() {
  const { store, areas } = useStore();

  return (
    <div style={{ paddingTop: 'calc(var(--header-h) + 2.5rem)' }}>
      {/* 1. Editorial Hero */}
      <section className="container" style={{ paddingBottom: 'var(--section-py)' }}>
        <div className="about-hero-grid">
          <div>
            <SectionHeading
              as="h1"
              eyebrow={`Câu Chuyện Về ${store.store_name}`}
              titleLines={[
                'Tâm Hồn Di Sản Việt,',
                'Tôi Luyện Qua Ánh Lửa',
              ]}
              subtitle="Với chúng tôi, ẩm thực cao cấp không nằm ở sự phô trương mà nằm ở khoảnh khắc thực khách cảm nhận trọn vẹn hương khói dịu, vị ngọt nguyên bản và sự chăm sóc tận tâm."
            />
            <Reveal delayMs={240}>
              <div style={{ marginTop: '2rem', display: 'flex', flexWrap: 'wrap', gap: '1rem' }}>
                <MagneticButton to="/reservation" variant="gold">
                  <span>Đặt Bàn Trải Nghiệm</span>
                  <ArrowUpRight size={16} />
                </MagneticButton>
                <MagneticButton to="/menu" variant="outline">
                  <span>Khám Phá Thực Đơn</span>
                </MagneticButton>
              </div>
            </Reveal>
          </div>

          <ParallaxImage
            src="https://images.unsplash.com/photo-1555396273-367ea4eb4db5?auto=format&fit=crop&w=1200&q=85"
            alt="Không gian bếp mở và phòng ăn sang trọng"
            aspectRatio="4 / 3.4"
            speed={0.08}
            priority
          />
        </div>
      </section>

      {/* 2. Culinary Philosophy — Cream Chapter */}
      <section className="section theme-cream">
        <div className="container">
          <SectionHeading
            align="center"
            eyebrow="Triết Lý Ẩm Thực"
            titleLines={['Ba Nguyên Tắc Bất Biến', 'Trong Gian Bếp Của Chúng Tôi']}
          />

          <div className="philosophy-pillars">
            <Reveal delayMs={60} className="pillar-card">
              <span className="pillar-card__icon">
                <Leaf size={22} />
              </span>
              <h3 className="font-display">Tôn Trọng Mùa Vụ Bản Địa</h3>
              <p>
                90% rau củ, thảo mộc và hải sản được thu hoạch trực tiếp từ các nông hộ hữu cơ Đà Lạt và ngư trường miền Trung trong vòng 18 giờ trước khi lên bàn tiệc.
              </p>
            </Reveal>

            <Reveal delayMs={140} className="pillar-card">
              <span className="pillar-card__icon">
                <Flame size={22} />
              </span>
              <h3 className="font-display">Kỹ Thuật Lửa Than Thuần Khiết</h3>
              <p>
                Sử dụng 100% than trắng Binchotan không khói độc kết hợp gỗ nhãn khô tự nhiên để điều khiển ba vùng nhiệt độ chuẩn xác đến từng độ C.
              </p>
            </Reveal>

            <Reveal delayMs={220} className="pillar-card">
              <span className="pillar-card__icon">
                <Wine size={22} />
              </span>
              <h3 className="font-display">Nghệ Thuật Hiếu Khách Tinh Tế</h3>
              <p>
                Từ ánh sáng trên mặt bàn đến nhiệt độ ly rượu vang, mọi chi tiết đều được cá nhân hóa theo nhịp độ thưởng thức riêng của từng vị khách.
              </p>
            </Reveal>
          </div>
        </div>
      </section>

      {/* 3. History Timeline */}
      <section className="section">
        <div className="container container--narrow">
          <SectionHeading
            eyebrow="Hành Trình Phát Triển"
            titleLines={['Dấu Ấn Thời Gian', '& Những Cột Mốc Đáng Nhớ']}
          />

          <div className="timeline-list">
            {TIMELINE.map((item, idx) => (
              <Reveal key={item.year} delayMs={idx * 90}>
                <div className="timeline-row">
                  <div className="timeline-row__year font-display">{item.year}</div>
                  <div className="timeline-row__content">
                    <h3 className="font-display">{item.title}</h3>
                    <p>{item.desc}</p>
                  </div>
                </div>
              </Reveal>
            ))}
          </div>
        </div>
      </section>

      {/* 4. Đội ngũ Đầu bếp */}
      <section className="section theme-dark-elevated" style={{ borderTop: '1px solid var(--border-subtle)' }}>
        <div className="container">
          <SectionHeading
            eyebrow="Đội Ngũ Sáng Tạo"
            titleLines={['Những Nghệ Nhân Đứng Sau', 'Mỗi Đêm Tiệc Thăng Hoa']}
          />

          <div className="chefs-grid">
            {CHEF_TEAM.map((chef, idx) => (
              <Reveal key={chef.name} delayMs={idx * 110}>
                <article className="chef-card">
                  <ParallaxImage
                    src={chef.image}
                    alt={chef.name}
                    aspectRatio="4 / 4.6"
                    speed={0.05}
                  />
                  <div className="chef-card__body">
                    <span className="font-mono" style={{ fontSize: '0.72rem', letterSpacing: '0.15em', color: 'var(--gold-400)', textTransform: 'uppercase' }}>
                      {chef.role}
                    </span>
                    <h3 className="font-display" style={{ fontSize: '1.75rem', marginTop: '0.3rem' }}>
                      {chef.name}
                    </h3>
                    <div style={{ display: 'inline-flex', alignItems: 'center', gap: '0.35rem', fontSize: '0.8rem', color: 'var(--gold-200)', marginTop: '0.35rem' }}>
                      <Award size={14} /> {chef.specialty}
                    </div>
                    <p style={{ fontSize: '0.88rem', color: 'var(--text-secondary)', marginTop: '0.7rem', lineHeight: 1.65 }}>
                      {chef.bio}
                    </p>
                  </div>
                </article>
              </Reveal>
            ))}
          </div>
        </div>
      </section>

      {/* 5. Không gian nhà hàng */}
      <section className="section theme-cream">
        <div className="container">
          <SectionHeading
            eyebrow="Kiến Trúc & Ánh Sáng"
            titleLines={['Không Gian Được Chạm Khắc', 'Từ Gỗ Sồi, Đồng Thau & Đá Tự Nhiên']}
            subtitle={`Hiện nhà hàng phục vụ ${areas.length} không gian chuyên biệt đáp ứng từ bàn đôi lãng mạn đến phòng tiệc VIP riêng tư.`}
          />
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(290px, 1fr))', gap: '1.5rem', marginTop: '2.5rem' }}>
            {[
              {
                title: 'Sảnh Chính & Quầy Bếp Lửa Mở',
                img: 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1000&q=85',
              },
              {
                title: 'Phòng Rượu Vang Bordeaux VIP',
                img: 'https://images.unsplash.com/photo-1559339352-11d035aa65de?auto=format&fit=crop&w=1000&q=85',
              },
              {
                title: 'Sân Vườn Thượng Uyển Dưới Ánh Nến',
                img: 'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?auto=format&fit=crop&w=1000&q=85',
              },
            ].map((sp, i) => (
              <Reveal key={sp.title} delayMs={i * 100}>
                <div style={{ borderRadius: 'var(--radius-md)', overflow: 'hidden', background: 'var(--bg-cream-elevated)', border: '1px solid var(--border-cream)' }}>
                  <ParallaxImage src={sp.img} alt={sp.title} aspectRatio="16 / 11" speed={0.05} />
                  <div style={{ padding: '1.15rem 1.35rem', fontWeight: 600 }}>
                    {sp.title}
                  </div>
                </div>
              </Reveal>
            ))}
          </div>
        </div>
      </section>

      <style>{`
        .about-hero-grid {
          display: grid;
          grid-template-columns: 1.05fr 0.95fr;
          gap: clamp(2rem, 5vw, 4.5rem);
          align-items: center;
        }
        .philosophy-pillars {
          margin-top: 3rem;
          display: grid;
          grid-template-columns: repeat(3, 1fr);
          gap: 1.75rem;
        }
        .pillar-card {
          padding: 2rem 1.8rem;
          border-radius: var(--radius-lg);
          background: var(--bg-cream-elevated);
          border: 1px solid var(--border-cream);
          box-shadow: var(--shadow-cream);
        }
        .pillar-card__icon {
          width: 46px;
          height: 46px;
          border-radius: 50%;
          background: rgba(122, 26, 40, 0.1);
          color: var(--wine-500);
          display: grid;
          place-items: center;
          margin-bottom: 1.2rem;
        }
        .pillar-card h3 {
          font-size: 1.6rem;
          margin-bottom: 0.65rem;
        }
        .pillar-card p {
          font-size: 0.92rem;
          color: var(--text-cream-secondary);
          line-height: 1.7;
        }
        .timeline-list {
          margin-top: 3rem;
          border-left: 1px solid var(--gold-border-strong);
          padding-left: 2rem;
          display: flex;
          flex-direction: column;
          gap: 2.4rem;
        }
        .timeline-row {
          position: relative;
          display: grid;
          grid-template-columns: 110px 1fr;
          gap: 1.5rem;
          align-items: baseline;
        }
        .timeline-row::before {
          content: '';
          position: absolute;
          left: calc(-2rem - 5px);
          top: 0.65rem;
          width: 9px;
          height: 9px;
          border-radius: 50%;
          background: var(--gold-400);
          box-shadow: 0 0 12px var(--gold-400);
        }
        .timeline-row__year {
          font-size: 2.3rem;
          color: var(--gold-300);
          line-height: 1;
        }
        .timeline-row__content h3 {
          font-size: 1.5rem;
          color: var(--text-primary);
        }
        .timeline-row__content p {
          margin-top: 0.45rem;
          color: var(--text-secondary);
          font-size: 0.92rem;
          line-height: 1.7;
        }
        .chefs-grid {
          margin-top: 3rem;
          display: grid;
          grid-template-columns: repeat(3, 1fr);
          gap: 1.85rem;
        }
        .chef-card {
          border-radius: var(--radius-lg);
          background: var(--bg-obsidian-card);
          border: 1px solid var(--border-subtle);
          overflow: hidden;
        }
        .chef-card__body {
          padding: 1.5rem;
        }

        @media (max-width: 960px) {
          .about-hero-grid,
          .philosophy-pillars,
          .chefs-grid {
            grid-template-columns: 1fr;
          }
          .timeline-row {
            grid-template-columns: 1fr;
            gap: 0.4rem;
          }
        }
      `}</style>
    </div>
  );
}
