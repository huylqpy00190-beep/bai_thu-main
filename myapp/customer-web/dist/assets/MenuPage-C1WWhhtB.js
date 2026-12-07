import{u as q,a as P,b as D,t as _,j as e,S as G,R as z,f as v,r as U}from"./index-CPFmzfEG.js";import{r as i}from"./vendor-Dm2XVCt7.js";import{S as F,l as K,t as O,X as Q,u as V,F as T,d as X,i as W,j as S}from"./icons-Bw3THLDT.js";const J=[{key:"ALL",label:"Mọi mức giá"},{key:"UNDER_400",label:"Dưới 400.000 ₫"},{key:"400_900",label:"400.000 ₫ – 900.000 ₫"},{key:"OVER_900",label:"Trên 900.000 ₫"}];function re(){const{categories:M,products:p,coupons:j,activeHappyHour:l,loading:L,openDishDetail:u}=q(),{items:d,addItem:$,updateQuantity:k,selectedCouponCode:H,setSelectedCouponCode:B,openCart:E}=P(),{notify:g}=D(),[c,b]=i.useState(""),[n,h]=i.useState(0),[s,N]=i.useState("ALL"),[x,C]=i.useState(!1),R=i.useMemo(()=>{const r=new Map;for(const t of d)r.set(t.product.product_id,t.quantity);return r},[d]),y=i.useMemo(()=>{const r=c.trim().toLowerCase();return p.filter(t=>!(n>0&&!(t.category_id===n||t.parent_category_id===n)||x&&!_(t.is_featured)&&!_(t.chef_recommended)||s==="UNDER_400"&&t.price>=4e5||s==="400_900"&&(t.price<4e5||t.price>9e5)||s==="OVER_900"&&t.price<=9e5||r&&!`${t.product_name} ${t.description} ${t.category_name} ${t.dietary_tags||""}`.toLowerCase().includes(r)))},[p,n,x,s,c]),A=i.useMemo(()=>{const r=new Map;for(const t of y){const a=t.category_name||"Thực đơn tuyển chọn",m=r.get(a)||[];m.push(t),r.set(a,m)}return Array.from(r.entries())},[y]),I=()=>{b(""),h(0),N("ALL"),C(!1)};return e.jsxs("div",{style:{paddingTop:"calc(var(--header-h) + 2.5rem)",paddingBottom:"5rem"},children:[e.jsxs("section",{className:"container",style:{marginBottom:"2.5rem"},children:[e.jsx(G,{as:"h1",eyebrow:"Thực Đơn Đương Đại • À La Carte & Tasting",titleLines:["Khám Phá Bản Giao Hưởng","Hương Vị Theo Mùa"],subtitle:"Chạm vào từng món ăn để xem chi tiết nguyên liệu, tùy chỉnh độ chín / khẩu vị riêng và đặt món trực tiếp tại bàn hoặc đính kèm lịch đặt bàn trước."}),(l||j.length>0)&&e.jsx(z,{delayMs:160,children:e.jsxs("div",{className:"menu-promo-bar",children:[l&&e.jsxs("span",{className:"badge-pill badge-pill--wine",children:[e.jsx(F,{size:13})," Đang diễn ra ",l.name,": Giảm trực tiếp"," ",l.discount_percent,"% trên giá món!"]}),j.map(r=>{const t=H.toUpperCase()===r.code.toUpperCase();return e.jsxs("button",{type:"button",onClick:()=>{B(t?"":r.code),g(t?`Đã gỡ mã ${r.code}`:`Đã chọn mã ưu đãi ${r.code}`,{kind:"info"})},className:`menu-coupon-chip font-mono ${t?"is-applied":""}`,children:[e.jsx(K,{size:12}),e.jsxs("span",{children:[r.code,":"," ",r.discount_type==="PERCENT"?`-${r.discount_value}%`:`-${v(r.discount_value)}`]})]},r.code)})]})})]}),e.jsx("div",{className:"menu-filter-sticky",children:e.jsxs("div",{className:"container menu-filter-inner",children:[e.jsxs("div",{className:"menu-search-box",children:[e.jsx(O,{size:17,color:"var(--gold-400)"}),e.jsx("input",{type:"search",value:c,onChange:r=>b(r.target.value),placeholder:"Tìm tên món ăn, Wagyu, Truffle, Hải sản, Cocktail...","aria-label":"Tìm kiếm món ăn"}),c&&e.jsx("button",{type:"button",onClick:()=>b(""),"aria-label":"Xóa từ khóa",style:{color:"var(--text-muted)"},children:e.jsx(Q,{size:15})})]}),e.jsxs("div",{className:"menu-subfilters",children:[e.jsxs("span",{className:"font-mono",style:{fontSize:"0.72rem",color:"var(--text-muted)",display:"inline-flex",alignItems:"center",gap:"0.35rem"},children:[e.jsx(V,{size:13})," LỌC GIÁ:"]}),J.map(r=>e.jsx("button",{type:"button",onClick:()=>N(r.key),className:`filter-pill ${s===r.key?"is-active":""}`,children:r.label},r.key)),e.jsxs("button",{type:"button",onClick:()=>C(r=>!r),className:`filter-pill ${x?"is-active":""}`,children:[e.jsx(T,{size:13})," Tuyệt tác Bếp trưởng"]})]}),e.jsxs("div",{className:"menu-cat-rail",role:"tablist","aria-label":"Danh mục món ăn",children:[e.jsxs("button",{type:"button",role:"tab","aria-selected":n===0,onClick:()=>h(0),className:`cat-tab ${n===0?"is-active":""}`,children:["Tất cả (",p.length,")"]}),M.map(r=>e.jsx("button",{type:"button",role:"tab","aria-selected":n===r.category_id,onClick:()=>h(r.category_id),className:`cat-tab ${n===r.category_id?"is-active":""}`,children:r.category_name},r.category_id))]})]})}),e.jsxs("div",{className:"container",style:{marginTop:"2.5rem"},children:[L?e.jsx("div",{className:"menu-cards-grid",children:Array.from({length:6}).map((r,t)=>e.jsx("div",{className:"skeleton",style:{height:"380px"}},t))}):y.length===0?e.jsxs("div",{style:{textAlign:"center",padding:"4rem 1.5rem",borderRadius:"var(--radius-lg)",border:"1px solid var(--border-subtle)",background:"rgba(255,255,255,0.02)"},children:[e.jsx("h3",{className:"font-display",style:{fontSize:"1.8rem"},children:"Không tìm thấy món ăn phù hợp bộ lọc"}),e.jsx("p",{style:{color:"var(--text-muted)",marginTop:"0.5rem"},children:"Hãy thử mở rộng khoảng giá hoặc xóa từ khóa tìm kiếm để xem toàn bộ thực đơn."}),e.jsx("button",{type:"button",onClick:I,className:"btn-luxury btn-luxury--outline",style:{marginTop:"1.25rem"},children:"Đặt Lại Bộ Lọc"})]}):A.map(([r,t])=>e.jsxs("section",{style:{marginBottom:"3.75rem"},children:[e.jsxs("div",{className:"menu-cat-heading",children:[e.jsx("h2",{className:"font-display",children:r}),e.jsxs("span",{className:"font-mono",children:[t.length," món"]})]}),e.jsx("div",{className:"menu-cards-grid",children:t.map((a,m)=>{const o=R.get(a.product_id)||0,f=a.stock_quantity<=0||!a.is_available;return e.jsx(z,{delayMs:Math.min(m*55,320),children:e.jsxs("article",{className:"dish-card",children:[e.jsxs("div",{className:"dish-card__media luxury-img-wrap",onClick:()=>u(a.product_id),"data-cursor":"Chi tiết",role:"button",tabIndex:0,onKeyDown:w=>{w.key==="Enter"&&u(a.product_id)},children:[e.jsx("img",{src:U(a.image_url),alt:a.product_name,loading:"lazy"}),e.jsxs("div",{className:"dish-card__badges",children:[_(a.is_featured)&&e.jsxs("span",{className:"badge-pill badge-pill--gold",children:[e.jsx(T,{size:11})," Signature"]}),a.happy_hour_percent?e.jsxs("span",{className:"badge-pill badge-pill--wine",children:["-",a.happy_hour_percent,"%"]}):null]}),f&&e.jsx("div",{className:"dish-card__soldout font-mono",children:"TẠM HẾT HÀNG"})]}),e.jsxs("div",{className:"dish-card__body",children:[e.jsxs("div",{className:"dish-card__meta font-mono",children:[e.jsxs("span",{children:[e.jsx(X,{size:12,style:{display:"inline",verticalAlign:"-2px"}})," ",a.prep_time_minutes||15,"p"]}),e.jsx("span",{children:f?"Hết phần":`Còn ${Math.floor(a.stock_quantity)} phần`})]}),e.jsx("h3",{className:"dish-card__title font-display",onClick:()=>u(a.product_id),children:a.product_name}),e.jsx("p",{className:"dish-card__desc",children:a.description||"Chế biến trực tiếp từ nguồn nguyên liệu tươi tuyển chọn trong ngày."}),e.jsxs("div",{className:"dish-card__footer",children:[e.jsxs("div",{children:[e.jsx("span",{className:"dish-card__price font-mono",children:v(a.price)}),a.original_price>a.price&&e.jsx("span",{className:"dish-card__old-price font-mono",children:v(a.original_price)})]}),o>0?e.jsxs("div",{className:"dish-card__stepper",children:[e.jsx("button",{type:"button",onClick:()=>k(a.product_id,o-1),"aria-label":"Giảm",children:e.jsx(W,{size:14})}),e.jsx("span",{className:"font-mono",children:o}),e.jsx("button",{type:"button",onClick:()=>{o<Math.floor(a.stock_quantity)?k(a.product_id,o+1):g("Đã đạt giới hạn số phần còn lại trong kho",{kind:"info"})},"aria-label":"Tăng",children:e.jsx(S,{size:14})})]}):e.jsxs("button",{type:"button",disabled:f,onClick:()=>{$(a,1)&&g(`Đã thêm ${a.product_name}`,{kind:"success"})},className:"dish-card__add-btn font-mono",children:[e.jsx(S,{size:14})," CHỌN MÓN"]})]})]})]})},a.product_id)})})]},r)),d.length>0&&e.jsx("div",{style:{textAlign:"center",marginTop:"1rem"},children:e.jsxs("button",{type:"button",onClick:E,className:"btn-luxury btn-luxury--gold",children:["Mở Khay Tuyển Chọn & Đặt Món (",d.reduce((r,t)=>r+t.quantity,0)," món)"]})})]}),e.jsx("style",{children:`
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
          padding: 0.36rem 0.8rem;
          border-radius: 99px;
          font-size: 0.75rem;
          border: 1px dashed var(--gold-border-strong);
          background: rgba(200, 164, 107, 0.08);
          color: var(--gold-200);
          transition: all 0.25s ease;
        }
        .menu-coupon-chip.is-applied {
          border-style: solid;
          background: var(--gold-400);
          color: #120e0c;
          font-weight: 600;
        }
        .menu-filter-sticky {
          position: sticky;
          top: var(--header-h);
          z-index: 50;
          background: rgba(12, 10, 9, 0.92);
          backdrop-filter: blur(16px);
          border-block: 1px solid var(--border-subtle);
          padding-block: 1rem;
        }
        .menu-filter-inner {
          display: flex;
          flex-direction: column;
          gap: 0.85rem;
        }
        .menu-search-box {
          display: flex;
          align-items: center;
          gap: 0.7rem;
          padding: 0.7rem 1rem;
          border-radius: var(--radius-pill);
          background: rgba(255, 255, 255, 0.045);
          border: 1px solid var(--border-strong);
        }
        .menu-search-box:focus-within {
          border-color: var(--gold-400);
        }
        .menu-search-box input {
          flex: 1;
          background: transparent;
          border: none;
          outline: none;
          font-size: 0.92rem;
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
          padding: 0.38rem 0.85rem;
          border-radius: 99px;
          font-size: 0.78rem;
          border: 1px solid var(--border-subtle);
          background: rgba(255, 255, 255, 0.025);
          color: var(--text-secondary);
          transition: all 0.25s ease;
        }
        .filter-pill:hover,
        .filter-pill.is-active {
          border-color: var(--gold-400);
          background: rgba(200, 164, 107, 0.16);
          color: var(--gold-200);
        }
        .menu-cat-rail {
          display: flex;
          gap: 0.5rem;
          overflow-x: auto;
          padding-bottom: 2px;
          scrollbar-width: none;
        }
        .menu-cat-rail::-webkit-scrollbar {
          display: none;
        }
        .cat-tab {
          padding: 0.5rem 1.05rem;
          border-radius: 99px;
          font-size: 0.82rem;
          font-weight: 500;
          white-space: nowrap;
          border: 1px solid var(--border-subtle);
          color: var(--text-secondary);
          transition: all 0.25s ease;
        }
        .cat-tab.is-active {
          background: var(--gold-400);
          border-color: var(--gold-400);
          color: #120e0c;
          font-weight: 600;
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
          font-size: clamp(1.75rem, 2.8vw, 2.4rem);
          color: var(--gold-200);
        }
        .menu-cat-heading span {
          font-size: 0.78rem;
          color: var(--text-muted);
        }
        .menu-cards-grid {
          display: grid;
          grid-template-columns: repeat(3, 1fr);
          gap: 1.65rem;
        }
        .dish-card {
          height: 100%;
          display: flex;
          flex-direction: column;
          border-radius: var(--radius-md);
          background: var(--bg-obsidian-card);
          border: 1px solid var(--border-subtle);
          overflow: hidden;
          transition: transform 0.4s var(--ease-luxury), border-color 0.35s ease;
        }
        .dish-card:hover {
          transform: translate3d(0, -5px, 0);
          border-color: var(--gold-border-strong);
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
          background: rgba(10, 8, 7, 0.72);
          display: grid;
          place-items: center;
          font-size: 0.8rem;
          letter-spacing: 0.18em;
          color: #f27483;
        }
        .dish-card__body {
          padding: 1.25rem 1.35rem 1.35rem;
          flex: 1;
          display: flex;
          flex-direction: column;
        }
        .dish-card__meta {
          display: flex;
          justify-content: space-between;
          font-size: 0.72rem;
          color: var(--text-muted);
        }
        .dish-card__title {
          font-size: 1.38rem;
          margin-top: 0.45rem;
          line-height: 1.22;
          cursor: pointer;
          transition: color 0.25s ease;
        }
        .dish-card__title:hover {
          color: var(--gold-300);
        }
        .dish-card__desc {
          margin-top: 0.55rem;
          font-size: 0.86rem;
          color: var(--text-secondary);
          line-height: 1.6;
          display: -webkit-box;
          -webkit-line-clamp: 2;
          -webkit-box-orient: vertical;
          overflow: hidden;
          flex: 1;
        }
        .dish-card__footer {
          margin-top: 1.15rem;
          padding-top: 0.9rem;
          border-top: 1px solid var(--border-subtle);
          display: flex;
          align-items: center;
          justify-content: space-between;
          gap: 0.75rem;
        }
        .dish-card__price {
          font-size: 1.02rem;
          font-weight: 600;
          color: var(--gold-300);
        }
        .dish-card__old-price {
          display: block;
          font-size: 0.76rem;
          color: var(--text-muted);
          text-decoration: line-through;
        }
        .dish-card__add-btn {
          display: inline-flex;
          align-items: center;
          gap: 0.35rem;
          padding: 0.48rem 0.9rem;
          border-radius: 99px;
          border: 1px solid var(--gold-border-strong);
          background: rgba(200, 164, 107, 0.1);
          color: var(--gold-200);
          font-size: 0.73rem;
          letter-spacing: 0.1em;
          transition: all 0.25s ease;
        }
        .dish-card__add-btn:hover:not(:disabled) {
          background: var(--gold-400);
          color: #120e0c;
        }
        .dish-card__add-btn:disabled {
          opacity: 0.4;
          cursor: not-allowed;
        }
        .dish-card__stepper {
          display: inline-flex;
          align-items: center;
          gap: 0.65rem;
          padding: 0.38rem 0.75rem;
          border-radius: 99px;
          background: var(--gold-400);
          color: #120e0c;
          font-weight: 700;
          font-size: 0.82rem;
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
      `})]})}export{re as MenuPage};
