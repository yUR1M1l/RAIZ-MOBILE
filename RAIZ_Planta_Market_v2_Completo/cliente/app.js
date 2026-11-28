/* RAIZ — App do Cliente (JavaScript) */

const logoSVG = `<svg class="logo-mark" viewBox="0 0 64 64" aria-hidden="true"><path d="M31 51C22 37 15 28 5 18c11-2 22 1 28 9 2 4 2 9-2 24Z" fill="#2D6A4F"/><path d="M33 50c1-19 5-31 20-39 3 13 0 24-7 30-4 4-8 6-13 9Z" fill="#52B788"/><path d="M31 27v29" stroke="#1B4332" stroke-width="3.4" stroke-linecap="round"/></svg><span>RAIZ Cliente</span>`;

const productSeed = [
  {id:1, name:'Costela de Adão', category:'plantas', seller:'Verde Vivo', price:79.90, emoji:'🌿', tag:'Interior', rating:4.8, reviews:120, stock:14, active:true, description:'Planta de interior de folhagem marcante, ideal para ambientes com luz indireta. Acrescenta um toque tropical e elegante ao espaço.', care:'Manter em luz indireta, regar quando a camada superficial do substrato estiver seca e evitar encharcamento.', size:'Médio porte', fragile:true},
  {id:2, name:'Zamioculca', category:'plantas', seller:'Flora Verde', price:49.90, emoji:'🌱', tag:'Fácil cuidado', rating:4.9, reviews:86, stock:18, active:true, description:'Espécie resistente e indicada para quem busca uma planta de baixa manutenção, com folhas brilhantes e crescimento compacto.', care:'Tolera meia-sombra. Regar moderadamente, deixando o substrato secar entre as regas.', size:'Pequeno porte', fragile:true},
  {id:3, name:'Lírio da Paz', category:'plantas', seller:'Casa Botânica', price:49.90, emoji:'🌾', tag:'Interior', rating:4.7, reviews:73, stock:9, active:true, description:'Planta ornamental de interior com folhagem verde intensa e flores claras, adequada para ambientes protegidos do sol direto.', care:'Prefere luz filtrada e substrato levemente úmido. Evitar exposição prolongada ao sol forte.', size:'Médio porte', fragile:true},
  {id:4, name:'Jiboia', category:'plantas', seller:'Verde Vivo', price:39.90, emoji:'🍃', tag:'Pendente', rating:4.9, reviews:142, stock:22, active:true, description:'Planta pendente versátil, indicada para prateleiras e vasos suspensos. Possui crescimento rápido em condições adequadas.', care:'Luz indireta ou meia-sombra. Regas moderadas, sem manter o solo constantemente encharcado.', size:'Pequeno porte', fragile:true},
  {id:5, name:'Vaso de Cerâmica', category:'vasos', seller:'Ateliê Terra', price:34.90, emoji:'🏺', tag:'Cerâmica', rating:4.8, reviews:54, stock:31, active:true, description:'Vaso decorativo de cerâmica para plantas de pequeno e médio porte, com acabamento neutro e uso em ambientes internos.', care:'Manusear com cuidado para evitar impactos. Conferir drenagem conforme a necessidade da espécie cultivada.', size:'Médio porte', fragile:true},
  {id:6, name:'Substrato Orgânico', category:'insumos', seller:'Raiz Forte', price:19.90, emoji:'🧺', tag:'Orgânico', rating:4.6, reviews:61, stock:40, active:true, description:'Mistura pronta para uso em vasos e jardineiras, desenvolvida para oferecer estrutura e matéria orgânica ao cultivo.', care:'Armazenar em local seco e protegido. Utilizar conforme a necessidade da espécie e do recipiente.', size:'Pacote 2 kg', fragile:false},
  {id:7, name:'Kit de Jardinagem', category:'ferramentas', seller:'Jardim & Cia', price:59.90, emoji:'🧰', tag:'3 peças', rating:4.8, reviews:47, stock:15, active:true, description:'Conjunto básico para manutenção de vasos e pequenos jardins, composto por ferramentas manuais para plantio e cuidado.', care:'Limpar e secar as ferramentas após o uso. Guardar em local protegido da umidade.', size:'Kit compacto', fragile:false},
  {id:8, name:'Cachepô Natural', category:'vasos', seller:'Ateliê Terra', price:44.90, emoji:'🪴', tag:'Decorativo', rating:4.7, reviews:39, stock:11, active:true, description:'Cachepô decorativo para composição de ambientes internos, pensado para acomodar vasos menores e valorizar a apresentação da planta.', care:'Evitar contato prolongado com água. Utilize um vaso interno para facilitar a drenagem.', size:'Médio porte', fragile:true}
];

// Helper de armazenamento local compartilhado
function getStorage(key, fallback) {
  try {
    const item = localStorage.getItem('raiz_' + key);
    return item ? JSON.parse(item) : fallback;
  } catch (e) {
    return fallback;
  }
}

function setStorage(key, value) {
  try {
    localStorage.setItem('raiz_' + key, JSON.stringify(value));
  } catch (e) {}
}

const state = {
  page: 'home',
  cart: getStorage('client_cart', []),
  favorites: getStorage('client_favorites', []),
  products: getStorage('products', structuredClone(productSeed)),
  orders: getStorage('orders', []),
  clientOrder: getStorage('client_active_order', null),
  rating: 0,
  filters: { category: 'todos', search: '' }
};

// Se os produtos salvos estiverem vazios, inicializa
if (!state.products || !state.products.length) {
  state.products = structuredClone(productSeed);
  setStorage('products', state.products);
}

const clientNavItems = [
  ['home', '⌂', 'Início'],
  ['catalog', '⌕', 'Buscar'],
  ['orders', '▣', 'Pedidos'],
  ['favorites', '♡', 'Favoritos'],
  ['profile', '☺', 'Perfil']
];

function money(v) {
  return `R$ ${Number(v).toFixed(2).replace('.', ',')}`;
}

function productById(id) {
  return state.products.find(p => p.id === Number(id)) || productSeed.find(p => p.id === Number(id));
}

function toast(msg) {
  const t = document.getElementById('toast');
  if (!t) return;
  t.textContent = msg;
  t.classList.add('show');
  clearTimeout(window.__toast);
  window.__toast = setTimeout(() => t.classList.remove('show'), 2000);
}

function pageTitle() {
  const all = {
    home: 'Início',
    catalog: 'Buscar produtos',
    orders: 'Meus pedidos',
    favorites: 'Favoritos',
    profile: 'Meu perfil',
    checkout: 'Checkout',
    orderSuccess: 'Pedido confirmado'
  };
  return all[state.page] || 'RAIZ Cliente';
}

function go(page) {
  state.page = page;
  renderApp();
  window.scrollTo(0, 0);
}

function renderApp() {
  const appContainer = document.getElementById('appView');
  const title = pageTitle();
  const currentUser = window.RaizDB?.auth?.getCurrentUser() || {
    nome: 'Ana Beatriz',
    email: 'ana.beatriz@email.com',
    role: 'cliente'
  };

  appContainer.innerHTML = `
    <div class="app-shell">
      <aside class="sidebar">
        <a class="logo" href="#home" onclick="go('home')">${logoSVG}</a>
        
        <div class="user-mini" style="cursor:pointer" onclick="go('profile')" title="Ver meu perfil">
          <div class="row">
            <div class="avatar" style="overflow:hidden">
              ${currentUser.avatar_url ? `<img src="${currentUser.avatar_url}" style="width:100%;height:100%;object-fit:cover" />` : '🪴'}
            </div>
            <div>
              <strong>${currentUser.nome ? currentUser.nome.split(' ')[0] : 'Ana'}</strong>
              <div class="tiny muted">${currentUser.email || 'Cliente RAIZ'}</div>
            </div>
          </div>
        </div>

        <nav class="side-nav">
          ${clientNavItems.map(([p, i, l]) => `
            <button class="nav-btn ${state.page === p ? 'active' : ''}" onclick="go('${p}')">
              <span class="nav-icon">${i}</span>${l}
            </button>
          `).join('')}
        </nav>

        <div class="sidebar-foot">
          <div class="hub-tag">
            <span>🌿</span>
            <span>Protótipo Acadêmico</span>
          </div>
          <a class="nav-btn" href="../dados/index.html">▤ Dados e cadastros</a>
          <a class="nav-btn" href="../index.html">↩ Central de Apps</a>
        </div>
      </aside>

      <main class="main">
        <header class="topbar">
          <div>
            <h2>${title}</h2>
            <div class="tiny muted">RAIZ • Marketplace de Plantas</div>
          </div>
          <div class="top-actions">
            <div id="topAuthContainer"></div>
            <button class="icon-btn" onclick="openCart()" title="Ver carrinho">
              🛒
              <span id="topCartCount" class="icon-badge ${cartCount() > 0 ? '' : 'hidden'}">${cartCount()}</span>
            </button>
            <button class="icon-btn" onclick="toast('Nenhuma notificação pendente')" title="Notificações">🔔</button>
            <a class="icon-btn mobile-only" href="../index.html" title="Voltar ao portal">↩</a>
          </div>
        </header>

        <div class="app-content" id="pageContent"></div>
      </main>
    </div>

    <nav class="bottom-nav">
      ${clientNavItems.map(([p, i, l]) => `
        <button class="nav-btn ${state.page === p ? 'active' : ''}" onclick="go('${p}')">
          <span class="nav-icon">${i}</span>
          <span>${l}</span>
        </button>
      `).join('')}
    </nav>
  `;

  if (window.RaizDB && window.RaizDB.renderAuthTopbar) {
    window.RaizDB.renderAuthTopbar(document.getElementById('topAuthContainer'), { role: 'cliente' });
  }

  renderPage();
}

function renderPage() {
  const c = document.getElementById('pageContent');
  if (!c) return;
  const currentUser = window.RaizDB?.auth?.getCurrentUser() || { nome: 'Ana Beatriz' };

  if (state.page === 'home') {
    c.innerHTML = `
      <section class="hero-card">
        <span class="badge green">Olá, ${currentUser.nome ? currentUser.nome.split(' ')[0] : 'Ana'} 👋</span>
        <h2 style="margin-top:12px">Plantas que transformam seu dia.</h2>
        <p>Encontre espécies, vasos, insumos e ferramentas em lojas especializadas.</p>
        <button class="btn btn-primary" onclick="go('catalog')">Ver ofertas</button>
        <div class="plant">🪴</div>
      </section>

      <div class="quick-cats">
        ${[
          ['plantas', '🌿', 'Plantas', 'Interior e exterior'],
          ['vasos', '🏺', 'Vasos', 'Cerâmica e decorativos'],
          ['insumos', '🌱', 'Insumos', 'Substratos e adubos'],
          ['ferramentas', '🧰', 'Ferramentas', 'Cuidados e manutenção']
        ].map(x => `
          <button class="quick-cat" onclick="setCategory('${x[0]}')">
            <div class="icon">${x[1]}</div>
            <div>
              <strong>${x[2]}</strong>
              <small>${x[3]}</small>
            </div>
          </button>
        `).join('')}
      </div>

      <div class="page-title">
        <div>
          <h1>Destaques</h1>
          <p>Produtos selecionados do marketplace.</p>
        </div>
        <button class="btn btn-outline" onclick="go('catalog')">Ver todos</button>
      </div>

      ${productGrid(state.products.slice(0, 4))}
    `;
    return;
  }

  if (state.page === 'catalog') {
    const filtered = filteredProducts();
    c.innerHTML = `
      <div class="page-title">
        <div>
          <h1>Buscar / Categoria</h1>
          <p>Use busca e filtros para encontrar produtos botânicos.</p>
        </div>
        <div class="searchbar">
          <span>🔎</span>
          <input value="${escapeAttr(state.filters.search)}" oninput="searchProducts(this.value)" placeholder="Buscar produto...">
        </div>
      </div>

      <div class="filter-line">
        ${['todos', 'plantas', 'vasos', 'insumos', 'ferramentas'].map(f => `
          <button class="chip ${state.filters.category === f ? 'active' : ''}" onclick="setCategory('${f}')">
            ${f === 'todos' ? 'Todos' : f[0].toUpperCase() + f.slice(1)}
          </button>
        `).join('')}
      </div>

      ${filtered.length ? productGrid(filtered) : `<div class="empty"><div class="big">🔎</div>Nenhum produto encontrado com os filtros atuais.</div>`}
    `;
    return;
  }

  if (state.page === 'favorites') {
    const favs = state.products.filter(p => state.favorites.includes(p.id));
    c.innerHTML = `
      <div class="page-title">
        <div>
          <h1>Favoritos</h1>
          <p>Produtos salvos para consultar e comprar depois.</p>
        </div>
      </div>
      ${favs.length ? productGrid(favs) : `<div class="empty"><div class="big">♡</div>Você ainda não favoritou nenhum produto.<br><br><button class="btn btn-primary" onclick="go('catalog')">Explorar catálogo</button></div>`}
    `;
    return;
  }

  if (state.page === 'orders') {
    c.innerHTML = clientOrdersPage();
    return;
  }

  if (state.page === 'checkout') {
    c.innerHTML = checkoutPage();
    return;
  }

  if (state.page === 'orderSuccess') {
    c.innerHTML = orderSuccessPage();
    return;
  }

  if (state.page === 'profile') {
    const user = window.RaizDB?.auth?.getCurrentUser() || {
      nome: 'Ana Beatriz',
      email: 'ana.beatriz@email.com',
      telefone: '(65) 99654-3210',
      endereco: 'Rua das Flores, 123',
      bairro: 'Jardim Primavera',
      cidade: 'Cáceres - MT • CEP 78200-000'
    };
    c.innerHTML = `
      <div class="page-title" style="display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:12px">
        <div>
          <h1>Meu perfil</h1>
          <p>Dados e preferências da sua conta.</p>
        </div>
        <a class="btn btn-outline" href="../login.html?role=cliente" style="font-size:13px;padding:8px 14px">
          🔐 Alternar Conta / Fazer Login
        </a>
      </div>
      <div class="grid-2">
        <div class="card">
          <div class="row">
            <div class="avatar" style="overflow:hidden">
              ${user.avatar_url ? `<img src="${user.avatar_url}" style="width:100%;height:100%;object-fit:cover" />` : '🪴'}
            </div>
            <div>
              <strong>${user.nome || 'Ana Beatriz'}</strong>
              <div class="small muted">${user.email || 'ana.beatriz@email.com'}</div>
              <span class="badge green" style="font-size:0.72rem;margin-top:4px">🪴 Perfil de Cliente</span>
            </div>
          </div>
          <div class="divider"></div>
          <div class="field">
            <label>Nome completo</label>
            <input class="input" id="profileNome" value="${escapeAttr(user.nome || 'Ana Beatriz')}">
          </div>
          <div class="field" style="margin-top:12px">
            <label>Telefone / WhatsApp</label>
            <input class="input" id="profileTel" value="${escapeAttr(user.telefone || '(65) 99654-3210')}">
          </div>
          <button class="btn btn-primary" style="margin-top:16px" onclick="toast('Dados atualizados com sucesso')">Salvar alterações</button>
        </div>

        <div class="card">
          <h3 style="margin-top:0">Endereço principal</h3>
          <div class="field">
            <label>Endereço e Número</label>
            <input class="input" id="profileEnd" value="${escapeAttr(user.endereco || 'Rua das Flores, 123')}">
          </div>
          <div class="field" style="margin-top:12px">
            <label>Bairro</label>
            <input class="input" id="profileBairro" value="${escapeAttr(user.bairro || 'Jardim Primavera')}">
          </div>
          <div class="field" style="margin-top:12px">
            <label>Cidade / UF</label>
            <input class="input" id="profileCidade" value="${escapeAttr(user.cidade || 'Cáceres - MT • CEP 78200-000')}">
          </div>
          <button class="btn btn-outline" style="margin-top:16px" onclick="toast('Endereço atualizado com sucesso')">Atualizar endereço</button>
        </div>
      </div>
    `;
    return;
  }
}

function filteredProducts() {
  const s = state.filters.search.toLowerCase().trim();
  return state.products.filter(p => {
    const matchCat = state.filters.category === 'todos' || p.category === state.filters.category;
    const matchText = `${p.name} ${p.seller} ${p.tag} ${p.description}`.toLowerCase().includes(s);
    return p.active && matchCat && matchText;
  });
}

function searchProducts(v) {
  state.filters.search = v;
  const filtered = filteredProducts();
  const c = document.getElementById('pageContent');
  if (state.page === 'catalog') {
    const gridContainer = c.querySelector('.product-grid') || c.querySelector('.empty');
    if (gridContainer) {
      if (filtered.length) {
        gridContainer.outerHTML = productGrid(filtered);
      } else {
        gridContainer.outerHTML = `<div class="empty"><div class="big">🔎</div>Nenhum produto encontrado.</div>`;
      }
    }
  }
}

function setCategory(cat) {
  state.filters.category = cat;
  state.page = 'catalog';
  renderApp();
}

function productGrid(arr) {
  return `
    <div class="product-grid">
      ${arr.map(p => `
        <article class="product-card">
          <div class="product-image" onclick="openProduct(${p.id})">
            ${p.emoji}
            <button class="fav-btn" onclick="event.stopPropagation(); toggleFav(${p.id})">
              ${state.favorites.includes(p.id) ? '♥' : '♡'}
            </button>
          </div>
          <div class="product-info">
            <span class="badge green">${p.tag}</span>
            <h3 onclick="openProduct(${p.id})" style="cursor:pointer">${p.name}</h3>
            <div class="seller">${p.seller}</div>
            <div class="rating">★★★★★ <span class="muted">(${p.reviews})</span></div>
            <div class="product-bottom">
              <div>
                <div class="money">${money(p.price)}</div>
                <div class="tiny muted">${p.stock} em estoque</div>
              </div>
              <button class="add-btn" onclick="addCart(${p.id})" title="Adicionar ao carrinho">＋</button>
            </div>
          </div>
        </article>
      `).join('')}
    </div>
  `;
}

function toggleFav(id) {
  if (state.favorites.includes(id)) {
    state.favorites = state.favorites.filter(x => x !== id);
    toast('Favorito removido');
  } else {
    state.favorites.push(id);
    toast('Produto adicionado aos favoritos');
  }
  setStorage('client_favorites', state.favorites);
  renderPage();
}

function openProduct(id) {
  const p = productById(id);
  if (!p) return;

  openModal(`
    <div class="modal-head">
      <h2>Detalhes do Produto</h2>
      <button class="icon-btn" onclick="closeModal()">✕</button>
    </div>
    <div class="modal-body">
      <div class="grid-2">
        <div class="card" style="background:linear-gradient(160deg,#F5FCF6,#E1F0E4);min-height:150px;display:grid;place-items:center;font-size:4.8rem">
          ${p.emoji}
        </div>
        <div>
          <span class="badge green">${p.tag}</span>
          <h1 style="font-size:1.35rem;margin:8px 0 3px">${p.name}</h1>
          <div class="rating">★★★★★ <span class="muted">${p.rating} (${p.reviews} avaliações)</span></div>
          <div class="money" style="font-size:1.35rem;margin:10px 0">${money(p.price)}</div>
          <p class="muted">${p.description}</p>
          <div class="card soft" style="padding:14px">
            <div class="small"><strong>🏪 Vendedor:</strong> ${p.seller}</div>
            <div class="small" style="margin-top:6px"><strong>📦 Porte:</strong> ${p.size}</div>
            <div class="small" style="margin-top:6px"><strong>🚚 Transporte:</strong> ${p.fragile ? 'Item frágil (cuidados especiais)' : 'Manuseio padrão'}</div>
          </div>
          <button class="btn btn-primary btn-block" style="margin-top:16px" onclick="addCart(${p.id}); closeModal()">
            Adicionar ao carrinho
          </button>
        </div>
      </div>
      <div class="card" style="margin-top:18px">
        <h3 style="margin-top:0">Orientações de cuidado botânico</h3>
        <p class="muted" style="margin-bottom:0">${p.care}</p>
      </div>
    </div>
  `, true);
}

function addCart(id) {
  const item = state.cart.find(x => x.id === id);
  if (item) {
    item.qty++;
  } else {
    state.cart.push({ id, qty: 1 });
  }
  setStorage('client_cart', state.cart);
  const p = productById(id);
  toast(`${p ? p.name : 'Produto'} adicionado ao carrinho`);
  updateCartBadge();
}

function cartCount() {
  return state.cart.reduce((a, b) => a + b.qty, 0);
}

function cartSubtotal() {
  return state.cart.reduce((s, i) => {
    const p = productById(i.id);
    return s + (p ? p.price * i.qty : 0);
  }, 0);
}

function updateCartBadge() {
  const x = document.getElementById('topCartCount');
  if (x) {
    const c = cartCount();
    x.textContent = c;
    x.classList.toggle('hidden', c === 0);
  }
  if (document.getElementById('cartDrawer').classList.contains('open')) {
    renderCart();
  }
}

function openCart() {
  renderCart();
  document.getElementById('overlay').classList.add('open');
  document.getElementById('cartDrawer').classList.add('open');
}

function closeDrawer() {
  document.getElementById('overlay').classList.remove('open');
  document.getElementById('cartDrawer').classList.remove('open');
}

function renderCart() {
  const d = document.getElementById('cartDrawer');
  const sub = cartSubtotal();
  const delivery = state.cart.length ? 15.90 : 0;

  d.innerHTML = `
    <div class="drawer-head">
      <div>
        <h2 style="margin:0">Meu Carrinho</h2>
        <div class="small muted">${cartCount()} item(ns) selecionado(s)</div>
      </div>
      <button class="icon-btn" onclick="closeDrawer()">✕</button>
    </div>
    <div class="drawer-body">
      ${state.cart.length ? state.cart.map(i => {
        const p = productById(i.id);
        if (!p) return '';
        return `
          <div class="list-item">
            <div class="thumb">${p.emoji}</div>
            <div class="list-main">
              <strong>${p.name}</strong>
              <small>${money(p.price)} cada</small>
              <div class="row" style="margin-top:8px">
                <button class="icon-btn" style="width:30px;height:30px" onclick="changeQty(${p.id}, -1)">−</button>
                <strong>${i.qty}</strong>
                <button class="icon-btn" style="width:30px;height:30px" onclick="changeQty(${p.id}, 1)">＋</button>
              </div>
            </div>
            <button class="icon-btn" onclick="removeCart(${p.id})" title="Remover item">🗑</button>
          </div>
        `;
      }).join('') : `
        <div class="empty">
          <div class="big">🛒</div>
          Seu carrinho está vazio.<br><br>
          <button class="btn btn-outline" onclick="closeDrawer(); go('catalog')">Explorar plantas</button>
        </div>
      `}
    </div>
    <div class="drawer-foot">
      <div class="row space">
        <span class="muted">Subtotal</span>
        <strong>${money(sub)}</strong>
      </div>
      <div class="row space" style="margin-top:7px">
        <span class="muted">Frete (Cáceres - MT)</span>
        <strong>${delivery ? money(delivery) : '—'}</strong>
      </div>
      <div class="divider"></div>
      <div class="row space">
        <strong>Total</strong>
        <strong class="money" style="font-size:1.25rem">${money(sub + delivery)}</strong>
      </div>
      <button class="btn btn-primary btn-block" style="margin-top:15px" ${!state.cart.length ? 'disabled style="opacity:.5;margin-top:15px"' : ''} onclick="startCheckout()">
        Finalizar compra
      </button>
    </div>
  `;
}

function changeQty(id, d) {
  const i = state.cart.find(x => x.id === id);
  if (!i) return;
  i.qty += d;
  if (i.qty <= 0) {
    state.cart = state.cart.filter(x => x.id !== id);
  }
  setStorage('client_cart', state.cart);
  renderCart();
  updateCartBadge();
}

function removeCart(id) {
  state.cart = state.cart.filter(x => x.id !== id);
  setStorage('client_cart', state.cart);
  renderCart();
  updateCartBadge();
  toast('Item removido do carrinho');
}

function startCheckout() {
  if (!state.cart.length) return;
  closeDrawer();
  state.page = 'checkout';
  renderApp();
}

function checkoutPage() {
  const sub = cartSubtotal();
  const delivery = 15.90;
  const total = sub + delivery;

  return `
    <div class="page-title">
      <div>
        <h1>Checkout</h1>
        <p>Revise os dados de entrega e forma de pagamento.</p>
      </div>
      <button class="btn btn-outline" onclick="openCart()">Editar carrinho</button>
    </div>

    <div class="order-summary">
      <div class="stack">
        <div class="card">
          <h3 style="margin-top:0">Endereço de entrega</h3>
          <div class="row space">
            <div>
              <strong>Rua das Flores, 123</strong>
              <div class="small muted">Jardim Verde • Cáceres - MT • CEP 78200-000</div>
            </div>
            <button class="btn btn-outline" onclick="toast('Endereço pronto para envio')">Alterar</button>
          </div>
        </div>

        <div class="card">
          <h3 style="margin-top:0">Forma de pagamento</h3>
          <label class="list-item" style="cursor:pointer">
            <input type="radio" name="pay" checked> 💳 Cartão de crédito (em até 3x sem juros)
          </label>
          <label class="list-item" style="cursor:pointer">
            <input type="radio" name="pay"> ◈ Pix (aprovação imediata)
          </label>
          <label class="list-item" style="cursor:pointer">
            <input type="radio" name="pay"> ▥ Boleto bancário
          </label>
        </div>
      </div>

      <div class="card checkout-summary">
        <h3 style="margin-top:0">Resumo do pedido</h3>
        ${state.cart.map(i => {
          const p = productById(i.id);
          return `
            <div class="row space small" style="margin:9px 0">
              <span>${i.qty}× ${p ? p.name : 'Item'}</span>
              <strong>${p ? money(p.price * i.qty) : '—'}</strong>
            </div>
          `;
        }).join('')}
        <div class="divider"></div>
        <div class="row space">
          <span>Subtotal</span>
          <strong>${money(sub)}</strong>
        </div>
        <div class="row space" style="margin-top:8px">
          <span>Entrega estimada</span>
          <strong>${money(delivery)}</strong>
        </div>
        <div class="divider"></div>
        <div class="row space">
          <strong>Total</strong>
          <strong class="money" style="font-size:1.25rem">${money(total)}</strong>
        </div>
        <button class="btn btn-primary btn-block" style="margin-top:16px" onclick="confirmOrder()">
          Confirmar pedido
        </button>
      </div>
    </div>
  `;
}

function confirmOrder() {
  const currentUser = window.RaizDB?.auth?.getCurrentUser() || { nome: 'Cliente RAIZ' };
  const id = 12000 + Math.floor(Math.random() * 800);
  const sub = cartSubtotal();
  const total = sub + 15.90;

  const newOrder = {
    id,
    customer: currentUser.nome || 'Cliente RAIZ',
    customerEmail: currentUser.email || '',
    date: 'Hoje, agora',
    items: structuredClone(state.cart).map(x => ({ productId: x.id, qty: x.qty })),
    status: 'Pendente',
    step: 0,
    subtotal: sub,
    total,
    address: currentUser.endereco || 'Rua das Flores, 123 • Cáceres - MT'
  };

  state.clientOrder = newOrder;
  setStorage('client_active_order', newOrder);

  // Sincroniza com a lista global de pedidos do ecossistema
  const globalOrders = getStorage('orders', []);
  globalOrders.unshift(newOrder);
  setStorage('orders', globalOrders);

  // Cria também uma oportunidade de entrega para o app do entregador
  const globalDeliveries = getStorage('deliveries', []);
  const mainProduct = productById(newOrder.items[0]?.productId) || { name: 'Plantas diversas', emoji: '🌿', fragile: true, size: 'Médio porte' };
  globalDeliveries.unshift({
    id: 5800 + Math.floor(Math.random() * 100),
    distance: '2,8 km',
    value: 15.90,
    pickup: 'Flora Verde',
    pickupAddress: 'Rua das Acácias, 45 • Cáceres - MT',
    drop: 'Jardim Verde',
    dropAddress: newOrder.address,
    item: mainProduct.name,
    productId: mainProduct.id,
    fragile: mainProduct.fragile,
    size: mainProduct.size,
    note: 'Transportar em embalagem protegida.'
  });
  setStorage('deliveries', globalDeliveries);

  // Sincroniza com PostgreSQL Online se configurado
  if (window.RaizDB && window.RaizDB.isConfigured()) {
    window.RaizDB.cliente.criarPedido(newOrder, newOrder.items);
  }

  // Sincroniza com API REST Backend se ativa
  if (window.RaizAPI) {
    window.RaizAPI.cliente.criarPedido({
      id: newOrder.id,
      cliente_nome: newOrder.customer,
      subtotal: newOrder.subtotal,
      frete: 15.90,
      total: newOrder.total,
      forma_pagamento: 'Pix',
      endereco_entrega: newOrder.address,
      itens: newOrder.items.map(it => {
        const pr = productById(it.productId) || {};
        return {
          produto_id: it.productId,
          produto_nome: pr.name || 'Produto Botânico',
          quantidade: it.qty,
          preco_unitario: pr.price || 49.90,
          emoji: pr.emoji || '🌿'
        };
      })
    }).catch(() => {});
  }

  // Limpa o carrinho
  state.cart = [];
  setStorage('client_cart', []);
  state.page = 'orderSuccess';
  renderApp();
}

function orderSuccessPage() {
  const o = state.clientOrder;
  return `
    <div class="card success-card">
      <div class="success-icon">✓</div>
      <h1 style="margin:0 0 8px">Pedido confirmado!</h1>
      <p class="muted">Seu pedido #${o ? o.id : ''} foi recebido com sucesso e já está sendo preparado pelo vendedor.</p>
      <div class="card soft" style="max-width:390px;margin:22px auto">
        <span class="small muted">Valor do pedido</span>
        <div class="money" style="font-size:1.7rem">${money(o ? o.total : 0)}</div>
      </div>
      <div class="row" style="justify-content:center;flex-wrap:wrap">
        <button class="btn btn-primary" onclick="go('orders')">Acompanhar pedido</button>
        <button class="btn btn-outline" onclick="go('home')">Voltar para o início</button>
      </div>
      <div style="font-size:5rem;margin-top:20px">🌱</div>
    </div>
  `;
}

function clientOrdersPage() {
  const o = state.clientOrder;
  return `
    <div class="page-title">
      <div>
        <h1>Meus Pedidos</h1>
        <p>Acompanhe em tempo real o status da compra e da entrega.</p>
      </div>
    </div>
    ${o ? `
      <div class="card">
        <div class="row space wrap">
          <div>
            <span class="badge green">Pedido #${o.id}</span>
            <h3 style="margin:8px 0 2px">${money(o.total)}</h3>
            <div class="small muted">${o.date} • ${o.address}</div>
          </div>
          <button class="btn btn-outline" onclick="advanceClientOrder()">Simular próximo status</button>
        </div>
        <div class="divider"></div>
        ${trackingTimeline(o.step || 0)}
        ${(o.step || 0) >= 3 ? `<button class="btn btn-primary" onclick="openRating()">Avaliar pedido</button>` : ''}
      </div>
    ` : `
      <div class="empty">
        <div class="big">📦</div>
        Nenhum pedido recente registrado.<br><br>
        <button class="btn btn-primary" onclick="go('catalog')">Fazer uma compra agora</button>
      </div>
    `}
  `;
}

function trackingTimeline(step) {
  const labels = [
    ['Pedido confirmado', 'Compra registrada e pagamento aprovado com sucesso'],
    ['Em preparação', 'Vendedor selecionando e embalando os itens botânicos'],
    ['Em transporte', 'Entregador retirou o pacote e está a caminho'],
    ['Entregue', 'Pedido entregue no endereço de destino']
  ];
  return `
    <div class="timeline">
      ${labels.map((x, i) => `
        <div class="timeline-step ${i < step ? 'done' : i === step ? 'current' : ''}">
          <div class="timeline-marker">
            <div class="timeline-dot">${i < step ? '✓' : ''}</div>
            <div class="timeline-line"></div>
          </div>
          <div class="timeline-copy">
            <strong>${x[0]}</strong>
            <small>${x[1]}</small>
          </div>
        </div>
      `).join('')}
    </div>
  `;
}

function advanceClientOrder() {
  if (!state.clientOrder) return;
  state.clientOrder.step = Math.min(3, (state.clientOrder.step || 0) + 1);
  const seq = ['Pendente', 'Em preparo', 'Enviado', 'Entregue'];
  state.clientOrder.status = seq[state.clientOrder.step];
  setStorage('client_active_order', state.clientOrder);
  renderPage();
  toast(`Status atualizado: ${state.clientOrder.status}`);
}

function openRating() {
  state.rating = 0;
  openModal(`
    <div class="modal-head">
      <h2>Avaliar pedido</h2>
      <button class="icon-btn" onclick="closeModal()">✕</button>
    </div>
    <div class="modal-body">
      <h3>Como foi a sua experiência com a RAIZ?</h3>
      <p class="muted">Sua avaliação ajuda outros clientes a escolherem as melhores espécies e vendedores.</p>
      <div class="stars">
        ${[1, 2, 3, 4, 5].map(i => `
          <button id="star${i}" class="star-btn" onclick="rate(${i})">★</button>
        `).join('')}
      </div>
      <textarea class="input" style="margin-top:14px" placeholder="Conte mais sobre as condições das plantas e rapidez da entrega (opcional)"></textarea>
      <button class="btn btn-primary btn-block" style="margin-top:15px" onclick="submitRating()">
        Enviar avaliação
      </button>
    </div>
  `);
}

function rate(n) {
  state.rating = n;
  for (let i = 1; i <= 5; i++) {
    const star = document.getElementById('star' + i);
    if (star) star.classList.toggle('on', i <= n);
  }
}

function submitRating() {
  if (!state.rating) {
    toast('Selecione ao menos uma estrela');
    return;
  }
  closeModal();
  toast('Avaliação enviada com sucesso! Obrigado!');
}

function openModal(html, wide = false) {
  const m = document.getElementById('modal');
  m.innerHTML = `<div class="modal-card ${wide ? 'wide' : ''}" onclick="event.stopPropagation()">${html}</div>`;
  m.classList.add('open');
}

function closeModal() {
  document.getElementById('modal').classList.remove('open');
}

function modalBackdrop(e) {
  if (e.target.id === 'modal') closeModal();
}

function escapeAttr(s = '') {
  return String(s).replaceAll('&', '&amp;').replaceAll('"', '&quot;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');
}

// Inicializa a aplicação
renderApp();

if (window.RaizDB) {
  window.RaizDB.renderDbStatusUI('App do Cliente');
  if (window.RaizDB.isConfigured()) {
    window.RaizDB.cliente.getProdutos().then(dbProds => {
      if (dbProds && dbProds.length) {
        state.products = dbProds;
        setStorage('products', dbProds);
        renderApp();
      }
    });
  }
}

window.addEventListener('raiz:auth-changed', () => {
  renderApp();
});


