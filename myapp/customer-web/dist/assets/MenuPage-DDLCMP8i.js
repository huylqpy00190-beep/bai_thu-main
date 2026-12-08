import{u as K,a as D,b as I,c as O,t as j,j as e,S as W,E as V,d as X,R as M,e as Q,f as k,g as J,r as Y,h as Z}from"./index-DmJCXzIj.js";import{r as l}from"./vendor-Dm2XVCt7.js";import{S as ee,l as re,s as ae,X as te,t as ne,F as T,d as ie,i as se,j as A,c as oe}from"./icons-BnG0QzAy.js";function me(){const{categories:R,products:c,coupons:w,activeHappyHour:s,loading:G,openDishDetail:h}=K(),{items:d,addItem:q,updateQuantity:z,selectedCouponCode:E,setSelectedCouponCode:P,openCart:B}=D(),{notify:b}=I(),{lang:N,tr:n,td:i}=O(),L=[{key:"ALL",label:n("Alle Preise","All Prices","Tất cả mức giá")},{key:"UNDER_15",label:n("Unter 15,00 €","Under 15,00 €","Dưới 15,00 €")},{key:"15_35",label:"15,00 € – 35,00 €"},{key:"OVER_35",label:n("Über 35,00 €","Over 35,00 €","Trên 35,00 €")}],[g,x]=l.useState(""),[o,f]=l.useState(0),[m,C]=l.useState("ALL"),[y,S]=l.useState(!1),H=l.useMemo(()=>{const r=new Map;for(const a of d)r.set(a.product.product_id,a.quantity);return r},[d]),_=l.useMemo(()=>{const r=g.trim().toLowerCase();return c.filter(a=>!(o>0&&!(a.category_id===o||a.parent_category_id===o)||y&&!j(a.is_featured)&&!j(a.chef_recommended)||m==="UNDER_15"&&a.price>=15||m==="15_35"&&(a.price<15||a.price>35)||m==="OVER_35"&&a.price<=35||r&&!`${a.product_name} ${i(a.product_name)} ${a.description} ${i(a.description)} ${a.category_name} ${i(a.category_name)} ${a.dietary_tags||""}`.toLowerCase().includes(r)))},[c,o,y,m,g,i]),U=l.useMemo(()=>{const r=new Map;for(const a of _){const t=i(a.category_name)||n("Spezialitäten des Hauses","House Specialties","Món ngon nhà hàng"),p=r.get(t)||[];p.push(a),r.set(t,p)}return Array.from(r.entries())},[_,i,n]),F=()=>{x(""),f(0),C("ALL"),S(!1)};return e.jsxs("div",{style:{paddingBottom:"5rem"},children:[e.jsxs("section",{className:"page-ambient-banner",children:[e.jsx(W,{intensity:.58}),e.jsx(V,{count:16}),e.jsxs("div",{className:"container",style:{position:"relative",zIndex:2},children:[e.jsx(X,{as:"h1",eyebrow:n("Speisekarte • Täglich frisch zubereitet","Restaurant Menu • Prepared Fresh Daily","Thực đơn nhà hàng • Chế biến tươi mỗi ngày"),titleLines:N==="de"?["Speisekarte vom Holzkohlegrill","& saisonale Küche"]:N==="en"?["Charcoal Grill Menu","& Seasonal Creations"]:["Thực Đơn Món Ngon","Nướng Than Hồng & Theo Mùa"],subtitle:n("Tippen Sie auf ein Gericht, um Zutaten einzusehen, Garstufen oder Wünsche anzugeben und direkt am Tisch oder zur Reservierung vorzubestellen.","Tap any dish for detailed ingredients, custom cooking notes, and direct table ordering or reservation pre-orders.","Chạm vào từng món để xem nguyên liệu chi tiết, ghi chú khẩu vị riêng (ít cay, độ chín...) và gọi món trực tiếp tại bàn hoặc đặt chuẩn bị trước khi đến.")}),(s||w.length>0)&&e.jsx(M,{delayMs:140,children:e.jsxs("div",{className:"menu-promo-bar",children:[s&&e.jsxs("span",{className:"badge-pill badge-pill--wine",children:[e.jsx(ee,{size:13})," ",e.jsx(Q,{speedSec:5,children:n(`Aktiv: ${s.name} — ${s.discount_percent}% Rabatt auf ausgewählte Speisen!`,`Active: ${s.name} — ${s.discount_percent}% off menu prices!`,`Đang áp dụng ${s.name}: Giảm ngay ${s.discount_percent}% trên giá món!`)})]}),w.map(r=>{const a=E.toUpperCase()===r.code.toUpperCase();return e.jsxs("button",{type:"button",onClick:()=>{P(a?"":r.code),b(a?n(`Gutschein ${r.code} entfernt`,`Removed code ${r.code}`,`Đã bỏ chọn mã ${r.code}`):n(`Gutschein ${r.code} aktiviert`,`Applied promo code ${r.code}`,`Đã áp dụng mã ưu đãi ${r.code}`),{kind:"info"})},className:`menu-coupon-chip font-mono ${a?"is-applied":""}`,children:[e.jsx(re,{size:12}),e.jsxs("span",{children:[r.code,":"," ",r.discount_type==="PERCENT"?`-${r.discount_value}%`:`-${k(r.discount_value)}`]})]},r.code)})]})})]})]}),e.jsx("div",{className:"menu-filter-sticky",children:e.jsxs("div",{className:"container menu-filter-inner",children:[e.jsxs("div",{className:"menu-search-box",children:[e.jsx(ae,{size:18,color:"var(--gold-300)"}),e.jsx("input",{type:"search",value:g,onChange:r=>x(r.target.value),placeholder:n("Gericht suchen, z. B. Wagyu, Hummer, Jakobsmuscheln, Wein...","Search dishes, e.g. Wagyu, lobster, scallops, wine...","Tìm tên món ăn, bò nướng, tôm hùm, sò điệp, rượu vang..."),"aria-label":n("Gerichte durchsuchen","Search dishes","Tìm kiếm món ăn")}),g&&e.jsx("button",{type:"button",onClick:()=>x(""),"aria-label":n("Suche löschen","Clear search","Xóa từ khóa"),style:{color:"var(--text-muted)"},children:e.jsx(te,{size:16})})]}),e.jsxs("div",{className:"menu-subfilters",children:[e.jsxs("span",{style:{fontSize:"0.78rem",fontWeight:600,color:"var(--gold-300)",display:"inline-flex",alignItems:"center",gap:"0.35rem",marginRight:"0.2rem"},children:[e.jsx(ne,{size:13})," ",n("Preis:","Price:","Khoảng giá:")]}),L.map(r=>e.jsx("button",{type:"button",onClick:()=>C(r.key),className:`filter-pill ${m===r.key?"is-active":""}`,children:r.label},r.key)),e.jsxs("button",{type:"button",onClick:()=>S(r=>!r),className:`filter-pill ${y?"is-active":""}`,children:[e.jsx(T,{size:13})," ",n("Empfehlung des Küchenchefs","Chef's Picks","Món ngon bếp trưởng gợi ý")]})]}),e.jsxs("div",{className:"menu-cat-rail",role:"tablist","aria-label":n("Kategorien","Categories","Nhóm món ăn"),children:[e.jsx("button",{type:"button",role:"tab","aria-selected":o===0,onClick:()=>f(0),className:`cat-tab ${o===0?"is-active":""}`,children:n(`Alle Gerichte (${c.length})`,`All Dishes (${c.length})`,`Tất cả món (${c.length})`)}),R.map(r=>e.jsx("button",{type:"button",role:"tab","aria-selected":o===r.category_id,onClick:()=>f(r.category_id),className:`cat-tab ${o===r.category_id?"is-active":""}`,children:i(r.category_name)},r.category_id))]})]})}),e.jsxs("div",{className:"container",style:{marginTop:"2.6rem"},children:[G?e.jsx("div",{className:"menu-cards-grid",children:Array.from({length:6}).map((r,a)=>e.jsx("div",{className:"skeleton",style:{height:"380px"}},a))}):_.length===0?e.jsxs("div",{style:{textAlign:"center",padding:"4rem 1.5rem",borderRadius:"var(--radius-lg)",border:"1px solid var(--gold-border)",background:"rgba(255, 248, 238, 0.03)"},children:[e.jsx("h3",{className:"font-display",style:{fontSize:"1.75rem"},children:n("Keine passenden Gerichte gefunden","No matching dishes found","Chưa tìm thấy món ăn phù hợp")}),e.jsx("p",{style:{color:"var(--text-secondary)",marginTop:"0.55rem"},children:n("Wählen Sie eine andere Kategorie oder setzen Sie die Filter zurück, um die gesamte Speisekarte zu sehen.","Try selecting another category or clearing your filters to view our full menu.","Bạn có thể đổi nhóm món khác hoặc xóa bộ lọc để xem đầy đủ thực đơn của nhà hàng.")}),e.jsx("button",{type:"button",onClick:F,className:"btn-luxury btn-luxury--outline",style:{marginTop:"1.3rem"},children:n("Alle Gerichte anzeigen","Reset All Filters","Xem lại toàn bộ món")})]}):U.map(([r,a])=>e.jsxs("section",{style:{marginBottom:"3.75rem"},children:[e.jsxs("div",{className:"menu-cat-heading",children:[e.jsx("h2",{className:"font-display",children:r}),e.jsxs("span",{children:[a.length," ",a.length===1?n("Gericht","dish","món"):n("Gerichte","dishes","món")]})]}),e.jsx("div",{className:"menu-cards-grid",children:a.map((t,p)=>{const u=H.get(t.product_id)||0,v=t.stock_quantity<=0||!t.is_available;return e.jsx(M,{delayMs:Math.min(p*35,180),children:e.jsxs(J,{as:"article",glareSheen:!0,className:"dish-card",children:[e.jsxs("div",{className:"dish-card__media luxury-img-wrap",onClick:()=>h(t.product_id),role:"button",tabIndex:0,onKeyDown:$=>{$.key==="Enter"&&h(t.product_id)},children:[e.jsx("img",{src:Y(t.image_url),alt:i(t.product_name),loading:"lazy"}),e.jsxs("div",{className:"dish-card__badges",children:[j(t.is_featured)&&e.jsxs("span",{className:"badge-pill badge-pill--gold",children:[e.jsx(T,{size:12})," ",n("Empfehlung","Signature","Món đặc sắc")]}),t.happy_hour_percent?e.jsxs("span",{className:"badge-pill badge-pill--wine",children:["-",t.happy_hour_percent,"%"]}):null]}),v&&e.jsx("div",{className:"dish-card__soldout",children:n("AUSVERKAUFT","SOLD OUT","TẠM HẾT MÓN")})]}),e.jsxs("div",{className:"dish-card__body",children:[e.jsxs("div",{className:"dish-card__meta",children:[e.jsxs("span",{children:[e.jsx(ie,{size:12,style:{display:"inline",verticalAlign:"-2px"}})," ",n(`ca. ${t.prep_time_minutes||15} Min.`,`~${t.prep_time_minutes||15} min`,`Khoảng ${t.prep_time_minutes||15} phút`)]}),e.jsx("span",{children:v?n("Ausverkauft","Sold out","Tạm hết"):n(`${Math.floor(t.stock_quantity)} verfügbar`,`${Math.floor(t.stock_quantity)} left`,`Còn ${Math.floor(t.stock_quantity)} phần`)})]}),e.jsx("h3",{className:"dish-card__title font-display",onClick:()=>h(t.product_id),children:i(t.product_name)}),e.jsx("p",{className:"dish-card__desc",children:t.description?i(t.description):n("Frisch auf Bestellung aus ausgewählten Tageszutaten zubereitet.","Prepared fresh to order using selected daily ingredients.","Chế biến nóng ngay khi gọi món từ nguồn nguyên liệu tươi tuyển chọn trong ngày.")}),e.jsxs("div",{className:"dish-card__footer",children:[e.jsxs("div",{children:[e.jsx("span",{className:"dish-card__price font-mono",children:k(t.price)}),t.original_price>t.price&&e.jsx("span",{className:"dish-card__old-price font-mono",children:k(t.original_price)})]}),u>0?e.jsxs("div",{className:"dish-card__stepper",children:[e.jsx("button",{type:"button",onClick:()=>z(t.product_id,u-1),"aria-label":n("Menge verringern","Decrease quantity","Giảm số lượng"),children:e.jsx(se,{size:14})}),e.jsx("span",{className:"font-mono",children:u}),e.jsx("button",{type:"button",onClick:()=>{u<Math.floor(t.stock_quantity)?z(t.product_id,u+1):b(n("Maximale Tagesverfügbarkeit erreicht","Maximum daily availability reached","Đã đạt số phần tối đa hiện có trong ngày"),{kind:"info"})},"aria-label":n("Menge erhöhen","Increase quantity","Tăng số lượng"),children:e.jsx(A,{size:14})})]}):e.jsxs("button",{type:"button",disabled:v,onClick:()=>{q(t,1)&&b(n(`"${i(t.product_name)}" zur Auswahl hinzugefügt`,`Added "${i(t.product_name)}" to your order`,`Đã thêm "${t.product_name}" vào giỏ món`),{kind:"success"})},className:"dish-card__add-btn",children:[e.jsx(A,{size:14})," ",n("Auswählen","Add","Chọn món")]})]})]})]})},t.product_id)})})]},r)),d.length>0&&e.jsx("div",{style:{textAlign:"center",marginTop:"1.25rem"},children:e.jsx(Z,{radius:"999px",speedSec:6.5,background:"transparent",children:e.jsxs("button",{type:"button",onClick:B,className:"btn-luxury btn-luxury--gold",children:[e.jsx(oe,{size:16}),e.jsx("span",{children:n(`Auswahl öffnen (${d.reduce((r,a)=>r+a.quantity,0)} Gerichte)`,`View Your Order (${d.reduce((r,a)=>r+a.quantity,0)} items)`,`Xem giỏ món đã chọn (${d.reduce((r,a)=>r+a.quantity,0)} món)`)})]})})})]}),e.jsx("style",{children:`
        .menu-promo-bar {
          margin-top: 1.5rem;
          display: flex;
          flex-wrap: wrap;
          align-items: center;
          gap: 0.65rem;
        }
        .menu-coupon-chip {
          display: inline-flex;
          align-items: center;
          gap: 0.4rem;
          padding: 0.38rem 0.85rem;
          border-radius: 99px;
          font-size: 0.78rem;
          border: 1px dashed var(--gold-border-strong);
          background: rgba(227, 162, 74, 0.1);
          color: var(--gold-200);
          transition: all 0.25s ease;
        }
        .menu-coupon-chip.is-applied {
          border-style: solid;
          background: var(--gold-400);
          color: #1a110c;
          font-weight: 700;
        }
        .menu-filter-sticky {
          position: relative;
          background: rgba(32, 23, 18, 0.85);
          backdrop-filter: blur(12px);
          border-bottom: 1px solid var(--gold-border);
          padding-block: 1.25rem;
        }
        .menu-filter-inner {
          display: flex;
          flex-direction: column;
          gap: 0.9rem;
        }
        .menu-search-box {
          display: flex;
          align-items: center;
          gap: 0.75rem;
          padding: 0.78rem 1.15rem;
          border-radius: var(--radius-pill);
          background: rgba(255, 248, 238, 0.06);
          border: 1px solid var(--border-strong);
          transition: border-color 0.25s ease, box-shadow 0.25s ease;
        }
        .menu-search-box:focus-within {
          border-color: var(--gold-300);
          box-shadow: 0 0 0 3px rgba(227, 162, 74, 0.15);
        }
        .menu-search-box input {
          flex: 1;
          background: transparent;
          border: none;
          outline: none;
          font-size: 0.94rem;
          color: var(--text-primary);
        }
        .menu-subfilters {
          display: flex;
          flex-wrap: wrap;
          align-items: center;
          gap: 0.5rem;
        }
        .filter-pill {
          display: inline-flex;
          align-items: center;
          gap: 0.35rem;
          padding: 0.4rem 0.9rem;
          border-radius: 99px;
          font-size: 0.8rem;
          font-weight: 500;
          border: 1px solid var(--border-subtle);
          background: rgba(255, 248, 238, 0.035);
          color: var(--text-secondary);
          transition: all 0.22s ease;
        }
        .filter-pill:hover,
        .filter-pill.is-active {
          border-color: var(--gold-300);
          background: rgba(227, 162, 74, 0.18);
          color: var(--gold-200);
          font-weight: 600;
        }
        .menu-cat-rail {
          display: flex;
          flex-wrap: wrap;
          gap: 0.5rem;
          padding-bottom: 2px;
        }
        .cat-tab {
          padding: 0.52rem 1.1rem;
          border-radius: 99px;
          font-size: 0.84rem;
          font-weight: 500;
          white-space: nowrap;
          border: 1px solid var(--border-subtle);
          background: rgba(255, 248, 238, 0.03);
          color: var(--text-secondary);
          transition: all 0.22s ease;
        }
        .cat-tab:hover {
          border-color: var(--gold-border-strong);
          color: var(--text-primary);
        }
        .cat-tab.is-active {
          background: linear-gradient(135deg, var(--gold-200), var(--gold-400));
          border-color: var(--gold-300);
          color: #1c120c;
          font-weight: 700;
          box-shadow: 0 6px 18px rgba(227, 162, 74, 0.28);
        }
        .menu-cat-heading {
          display: flex;
          align-items: baseline;
          justify-content: space-between;
          padding-bottom: 0.85rem;
          margin-bottom: 1.65rem;
          border-bottom: 1px solid var(--gold-border);
        }
        .menu-cat-heading h2 {
          font-size: clamp(1.65rem, 2.6vw, 2.25rem);
          color: var(--gold-200);
        }
        .menu-cat-heading span {
          font-size: 0.82rem;
          font-weight: 600;
          color: var(--gold-300);
        }
        .menu-cards-grid {
          display: grid;
          grid-template-columns: repeat(3, 1fr);
          gap: 1.7rem;
        }
        .dish-card {
          height: 100%;
          display: flex;
          flex-direction: column;
          border-radius: var(--radius-md);
          background: linear-gradient(165deg, var(--bg-obsidian-elevated) 0%, var(--bg-obsidian-card) 100%);
          border: 1px solid var(--gold-border);
          box-shadow: var(--shadow-card);
          overflow: hidden;
          transition: transform 0.38s var(--ease-luxury), border-color 0.32s ease, box-shadow 0.32s ease;
        }
        .dish-card:hover {
          transform: translate3d(0, -5px, 0);
          border-color: var(--gold-300);
          box-shadow: 0 22px 46px -14px rgba(0, 0, 0, 0.65), 0 0 24px rgba(227, 162, 74, 0.12);
        }
        .dish-card__media {
          aspect-ratio: 16 / 10.5;
          cursor: pointer;
        }
        .dish-card__badges {
          position: absolute;
          top: 0.75rem;
          left: 0.75rem;
          display: flex;
          gap: 0.4rem;
          flex-wrap: wrap;
        }
        .dish-card__soldout {
          position: absolute;
          inset: 0;
          background: rgba(16, 11, 8, 0.76);
          display: grid;
          place-items: center;
          font-size: 0.82rem;
          font-weight: 700;
          letter-spacing: 0.12em;
          color: #ff9494;
        }
        .dish-card__body {
          padding: 1.25rem 1.35rem 1.4rem;
          flex: 1;
          display: flex;
          flex-direction: column;
        }
        .dish-card__meta {
          display: flex;
          justify-content: space-between;
          font-size: 0.76rem;
          font-weight: 500;
          color: var(--text-muted);
        }
        .dish-card__title {
          font-size: 1.28rem;
          margin-top: 0.48rem;
          line-height: 1.3;
          cursor: pointer;
          transition: color 0.25s ease;
        }
        .dish-card__title:hover {
          color: var(--gold-200);
        }
        .dish-card__desc {
          margin-top: 0.58rem;
          font-size: 0.88rem;
          color: var(--text-secondary);
          line-height: 1.65;
          flex: 1;
        }
        .dish-card__footer {
          margin-top: 1.15rem;
          padding-top: 0.92rem;
          border-top: 1px solid var(--border-subtle);
          display: flex;
          align-items: center;
          justify-content: space-between;
          gap: 0.75rem;
        }
        .dish-card__price {
          font-size: 1.06rem;
          font-weight: 700;
          color: var(--gold-300);
        }
        .dish-card__old-price {
          display: block;
          font-size: 0.78rem;
          color: var(--text-muted);
          text-decoration: line-through;
        }
        .dish-card__add-btn {
          display: inline-flex;
          align-items: center;
          gap: 0.35rem;
          padding: 0.5rem 0.98rem;
          border-radius: 99px;
          border: 1px solid var(--gold-border-strong);
          background: rgba(227, 162, 74, 0.14);
          color: var(--gold-200);
          font-size: 0.8rem;
          font-weight: 600;
          transition: all 0.22s ease;
        }
        .dish-card__add-btn:hover:not(:disabled) {
          background: linear-gradient(135deg, var(--gold-200), var(--gold-400));
          color: #1c120c;
        }
        .dish-card__add-btn:disabled {
          opacity: 0.4;
          cursor: not-allowed;
        }
        .dish-card__stepper {
          display: inline-flex;
          align-items: center;
          gap: 0.65rem;
          padding: 0.4rem 0.78rem;
          border-radius: 99px;
          background: var(--gold-400);
          color: #1a110c;
          font-weight: 700;
          font-size: 0.84rem;
        }

        @media (max-width: 1024px) {
          .menu-cards-grid {
            grid-template-columns: repeat(2, 1fr);
          }
        }
        @media (max-width: 640px) {
          .menu-cards-grid {
            grid-template-columns: 1fr;
          }
        }
      `})]})}export{me as MenuPage};
