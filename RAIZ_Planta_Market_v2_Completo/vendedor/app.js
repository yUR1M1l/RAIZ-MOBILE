/* RAIZ — App do Vendedor (JavaScript) */

const logoSVG = `<svg class="logo-mark" viewBox="0 0 64 64" aria-hidden="true"><path d="M31 51C22 37 15 28 5 18c11-2 22 1 28 9 2 4 2 9-2 24Z" fill="#2D6A4F"/><path d="M33 50c1-19 5-31 20-39 3 13 0 24-7 30-4 4-8 6-13 9Z" fill="#52B788"/><path d="M31 27v29" stroke="#1B4332" stroke-width="3.4" stroke-linecap="round"/></svg><span>RAIZ Vendedor</span>`;

const productSeed = [
  {id:1, name:'Costela de Adão', category:'plantas', seller:'Flora Verde', price:79.90, emoji:'🌿', tag:'Interior', rating:4.8, reviews:120, stock:14, active:true, description:'Planta de interior de folhagem marcante, ideal para ambientes com luz indireta.', care:'Manter em luz indireta, regar quando a camada superficial secar.', size:'Médio porte', fragile:true},
  {id:2, name:'Zamioculca', category:'plantas', seller:'Flora Verde', price:49.90, emoji:'🌱', tag:'Fácil cuidado', rating:4.9, reviews:86, stock:18, active:true, description:'Espécie resistente e indicada para quem busca baixa manutenção.', care:'Tolera meia-sombra. Regar moderadamente.', size:'Pequeno porte', fragile:true},
  {id:3, name:'Lírio da Paz', category:'plantas', seller:'Flora Verde', price:49.90, emoji:'🌾', tag:'Interior', rating:4.7, reviews:73, stock:9, active:true, description:'Planta ornamental com folhagem verde intensa e flores claras.', care:'Prefere luz filtrada e solo levemente úmido.', size:'Médio porte', fragile:true},
  {id:4, name:'Jiboia', category:'plantas', seller:'Flora Verde', price:39.90, emoji:'🍃', tag:'Pendente', rating:4.9, reviews:142, stock:22, active:true, description:'Planta pendente versátil, indicada para prateleiras e vasos suspensos.', care:'Luz indireta ou meia-sombra.', size:'Pequeno porte', fragile:true},
  {id:5, name:'Vaso de Cerâmica Terracota', category:'vasos', seller:'Flora Verde', price:34.90, emoji:'🏺', tag:'Cerâmica', rating:4.8, reviews:54, stock:31, active:true, description:'Vaso decorativo de cerâmica artesanal.', care:'Manusear com cuidado para evitar impactos.', size:'Médio porte', fragile:true},
  {id:6, name:'Substrato Orgânico Premium', category:'insumos', seller:'Flora Verde', price:19.90, emoji:'🧺', tag:'Orgânico', rating:4.6, reviews:61, stock:40, active:true, description:'Mistura pronta com matéria orgânica selecionada.', care:'Armazenar em local seco e ventilado.', size:'Pacote 2 kg', fragile:false},
  {id:7, name:'Kit de Jardinagem Manual', category:'ferramentas', seller:'Flora Verde', price:59.90, emoji:'🧰', tag:'3 peças', rating:4.8, reviews:47, stock:15, active:true, description:'Conjunto básico de ferramentas manuais.', care:'Limpar e secar após o uso.', size:'Kit compacto', fragile:false},
  {id:8, name:'Cachepô Artesanal', category:'vasos', seller:'Flora Verde', price:44.90, emoji:'🪴', tag:'Decorativo', rating:4.7, reviews:39, stock:11, active:true, description:'Cachepô rústico para ambientes aconchegantes.', care:'Evitar contato prolongado com água parada.', size:'Médio porte', fragile:true}
];

const initialOrders = [
  {id:12345, customer:'Fernanda Almeida', date:'10/09/2026 • 14:30', items:[{productId:1, qty:1}, {productId:5, qty:1}], status:'Pendente', subtotal:114.80, total:116.82, address:'Rua das Flores, 123 • Cáceres - MT'},
  {id:12344, customer:'Carlos M. Silva', date:'10/09/2026 • 11:20', items:[{productId:2, qty:1}], status:'Em preparo', subtotal:49.90, total:49.90, address:'Av. São João, 310 • Cáceres - MT'},
  {id:12343, customer:'Juliana Pereira', date:'09/09/2026 • 16:45', items:[{productId:1, qty:2}], status:'Enviado', subtotal:159.80, total:189.70, address:'Rua dos Ipês, 88 • Cáceres - MT'}
];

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

const currentUser = window.RaizDB?.auth?.getCurrentUser();
const isRealUser = currentUser && window.RaizDB?.auth?.isDemoUser ? !window.RaizDB.auth.isDemoUser(currentUser) : false;

const state = {
  page: 'home',
  products: getStorage('products', structuredClone(productSeed)),
  orders: isRealUser ? getStorage('orders', []) : getStorage('orders', structuredClone(initialOrders)),
  storeInfo: getStorage('store_info', {
    name: isRealUser && currentUser?.nome ? `Viveiro ${currentUser.nome.split(' ')[0]}` : 'Flora Verde',
    tagline: 'Plantas que transformam espaços',
    description: 'Especializada em plantas de interior, vasos de cerâmica artesanal e substratos nobres em Cáceres - MT.',
    hours: 'Seg–Sáb, 08:00–18:00',
    address: 'Av. São João, 310 • Cáceres - MT'
  }),
  orderFilter: 'todos'
};

if (!state.products || !state.products.length) {
  state.products = structuredClone(productSeed);
  setStorage('products', state.products);
}

if (!isRealUser && (!state.orders || !state.orders.length)) {
  state.orders = structuredClone(initialOrders);
  setStorage('orders', state.orders);
}

const sellerNavItems = [
  ['home', '⌂', 'Início'],
  ['products', '▦', 'Produtos'],
  ['sellerOrders', '▣', 'Pedidos'],
  ['store', '🏪', 'Loja'],
  ['stats', '▥', 'Estatísticas']
];

function money(v) {
  return `R$ ${Number(v).toFixed(2).replace('.', ',')}`;
}

function productById(id) {
  return state.products.find(p => p.id === Number(id));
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
    home: 'Painel da Loja',
    products: 'Meus Produtos',
    sellerOrders: 'Gestão de Pedidos',
    store: 'Minha Loja',
    stats: 'Estatísticas de Desempenho'
  };
  return all[state.page] || 'RAIZ Vendedor';
}

function go(page) {
  state.page = page;
  renderApp();
  window.scrollTo(0, 0);
}

function renderApp() {
  const appContainer = document.getElementById('appView');
  const title = pageTitle();
  const pendingCount = state.orders.filter(o => o.status === 'Pendente').length;
  const currentUser = window.RaizDB?.auth?.getCurrentUser() || {
    nome: 'Flora Verde (Lojista)',
    email: 'contato@floraverde.com',
    role: 'vendedor'
  };

  appContainer.innerHTML = `
    <div class="app-shell">
      <aside class="sidebar">
        <a class="logo" href="#home" onclick="go('home')">${logoSVG}</a>
        
        <div class="user-mini" style="cursor:pointer" onclick="go('store')" title="Ver minha loja">
          <div class="row">
            <div class="avatar" style="overflow:hidden">
              ${currentUser.avatar_url ? `<img src="${currentUser.avatar_url}" style="width:100%;height:100%;object-fit:cover" />` : '🏪'}
            </div>
            <div>
              <strong>${currentUser.nome || 'Lojista Flora'}</strong>
              <div class="tiny muted">${currentUser.email || state.storeInfo.name}</div>
            </div>
          </div>
        </div>

        <nav class="side-nav">
          ${sellerNavItems.map(([p, i, l]) => `
            <button class="nav-btn ${state.page === p ? 'active' : ''}" onclick="go('${p}')">
              <span class="nav-icon">${i}</span>${l}
              ${p === 'sellerOrders' && pendingCount > 0 ? `<span class="badge orange" style="margin-left:auto;padding:2px 7px;font-size:.7rem">${pendingCount}</span>` : ''}
            </button>
          `).join('')}
        </nav>

        <div class="sidebar-foot">
          <div class="hub-tag">
            <span>🌿</span>
            <span>Painel do Parceiro</span>
          </div>
          <a class="nav-btn" href="../dados/index.html">▤ Dados / CRUD online-offline</a>
          <a class="nav-btn" href="../index.html">↩ Central de Apps</a>
        </div>
      </aside>

      <main class="main">
        <header class="topbar">
          <div>
            <h2>${title}</h2>
            <div class="tiny muted">RAIZ • ${state.storeInfo.name}</div>
          </div>
          <div class="top-actions">
            <div id="topAuthContainer"></div>
            <button class="btn btn-primary" onclick="openProductEditor()" style="padding:7px 10px;font-size:.76rem">
              ＋ Produto
            </button>
            <button class="icon-btn" onclick="toast('Nenhuma nova notificação de venda')" title="Notificações">🔔</button>
            <a class="icon-btn mobile-only" href="../index.html" title="Voltar ao portal">↩</a>
          </div>
        </header>

        <div class="app-content" id="pageContent"></div>
      </main>
    </div>

    <nav class="bottom-nav">
      ${sellerNavItems.map(([p, i, l]) => `
        <button class="nav-btn ${state.page === p ? 'active' : ''}" onclick="go('${p}')">
          <span class="nav-icon">${i}</span>
          <span>${l}</span>
          ${p === 'sellerOrders' && pendingCount > 0 ? `<span class="icon-badge">${pendingCount}</span>` : ''}
        </button>
      `).join('')}
    </nav>
  `;

  if (window.RaizDB && window.RaizDB.renderAuthTopbar) {
    window.RaizDB.renderAuthTopbar(document.getElementById('topAuthContainer'), { role: 'vendedor' });
  }

  renderPage();
}

function renderPage() {
  const c = document.getElementById('pageContent');
  if (!c) return;

  if (state.page === 'home') {
    const user = window.RaizDB?.auth?.getCurrentUser() || { nome: 'Flora Verde' };
    const userIsReal = user && window.RaizDB?.auth?.isDemoUser ? !window.RaizDB.auth.isDemoUser(user) : false;
    const pending = state.orders.filter(o => o.status === 'Pendente').length;
    const activeProducts = state.products.filter(p => p.active).length;
    const salesTotal = state.orders.filter(o => o.status !== 'Cancelado').reduce((sum, o) => sum + (o.total || 0), 0);
    const salesFormatted = userIsReal ? money(salesTotal) : 'R$ 1.250,00';
    const viewsFormatted = userIsReal ? (state.orders.length ? '124' : '0') : '1.430';

    c.innerHTML = `
      <div class="page-title">
        <div>
          <h1>Olá, ${user.nome ? user.nome.split(' ')[0] : 'Lojista'}!</h1>
          <p>Confira o resumo operacional e os pedidos da sua loja hoje.</p>
        </div>
      </div>

      <div class="grid-4">
        <div class="card metric">
          <div class="label">Vendas neste mês</div>
          <div class="value">${salesFormatted}</div>
          <div class="trend">${userIsReal ? '● Atualizado em tempo real' : '↑ 12% vs. mês anterior'}</div>
        </div>
        <div class="card metric">
          <div class="label">Produtos ativos</div>
          <div class="value">${activeProducts}</div>
          <div class="small muted" style="margin-top:3px">${state.products.length} no catálogo</div>
        </div>
        <div class="card metric">
          <div class="label">Pedidos pendentes</div>
          <div class="value" style="color:${pending > 0 ? 'var(--terracotta)' : 'var(--ever)'}">${pending}</div>
          <div class="small muted" style="margin-top:3px">Aguardando separação</div>
        </div>
        <div class="card metric">
          <div class="label">Visualizações na vitrine</div>
          <div class="value">${viewsFormatted}</div>
          <div class="trend">${userIsReal ? '● Vitrine ativa' : '↑ 24% esta semana'}</div>
        </div>
      </div>

      <div class="grid-2" style="margin-top:18px">
        <div class="card">
          <h3 style="margin-top:0">Acesso rápido</h3>
          <div class="grid-2">
            <div class="quick-cat" onclick="go('products')">
              <div class="icon">▦</div>
              <div>
                <strong>Meus produtos</strong>
                <small>${state.products.length} cadastrados</small>
              </div>
            </div>
            <div class="quick-cat" onclick="go('sellerOrders')">
              <div class="icon">▣</div>
              <div>
                <strong>Pedidos</strong>
                <small>${pending} pendente(s)</small>
              </div>
            </div>
            <div class="quick-cat" onclick="go('stats')">
              <div class="icon">▥</div>
              <div>
                <strong>Estatísticas</strong>
                <small>Gráficos de vendas</small>
              </div>
            </div>
            <div class="quick-cat" onclick="go('store')">
              <div class="icon">🏪</div>
              <div>
                <strong>Minha loja</strong>
                <small>Editar dados e perfil</small>
              </div>
            </div>
          </div>
        </div>

        <div class="hero-card" style="min-height:230px">
          <span class="badge green">Sua vitrine digital</span>
          <h2 style="margin-top:10px">Plantas conectam pessoas!</h2>
          <p>Mantenha produtos com estoque atualizado e prepare pedidos com carinho para encantar seus clientes botânicos.</p>
          <div class="plant">🌿</div>
        </div>
      </div>
    `;
    return;
  }

  if (state.page === 'products') {
    c.innerHTML = sellerProductsPage();
    return;
  }

  if (state.page === 'sellerOrders') {
    c.innerHTML = sellerOrdersPage();
    return;
  }

  if (state.page === 'store') {
    c.innerHTML = storePage();
    return;
  }

  if (state.page === 'stats') {
    c.innerHTML = statsPage();
    return;
  }
}

function sellerProductsPage() {
  return `
    <div class="page-title">
      <div>
        <h1>Meus Produtos</h1>
        <p>Cadastre novas espécies, edite preços, pause itens ou controle o estoque.</p>
      </div>
      <button class="btn btn-primary" onclick="openProductEditor()">＋ Adicionar produto</button>
    </div>

    <div class="card">
      <div class="searchbar" style="max-width:420px;margin-bottom:16px">
        <span>🔎</span>
        <input placeholder="Buscar produto por nome ou categoria..." oninput="filterSellerProducts(this.value)">
      </div>
      <div id="sellerProductsList" class="list">
        ${sellerProductItems(state.products)}
      </div>
    </div>
  `;
}

function sellerProductItems(arr) {
  if (!arr.length) {
    return `<div class="empty"><div class="big">🌱</div>Nenhum produto cadastrado com esse termo.</div>`;
  }
  return arr.map(p => `
    <div class="list-item">
      <div class="thumb">${p.emoji}</div>
      <div class="list-main">
        <strong>${p.name}</strong>
        <small>${money(p.price)} • Estoque: ${p.stock} un. • ${p.category}</small>
      </div>
      <span class="badge ${p.active ? 'green' : 'orange'}">
        ${p.active ? '● Ativo' : '○ Pausado'}
      </span>
      <button class="icon-btn" onclick="openProductEditor(${p.id})" title="Editar produto">✎</button>
    </div>
  `).join('');
}

function filterSellerProducts(v) {
  const s = v.toLowerCase().trim();
  const filtered = state.products.filter(p => 
    p.name.toLowerCase().includes(s) || p.category.toLowerCase().includes(s)
  );
  document.getElementById('sellerProductsList').innerHTML = sellerProductItems(filtered);
}

function openProductEditor(id = null) {
  const p = id ? productById(id) : {
    id: null,
    name: '',
    category: 'plantas',
    price: '',
    stock: 10,
    description: '',
    active: true,
    emoji: '🌿',
    seller: state.storeInfo.name,
    tag: 'Novo',
    rating: 5.0,
    reviews: 1,
    care: 'Regar moderadamente e manter em local bem iluminado.',
    size: 'Médio porte',
    fragile: true
  };

  openModal(`
    <div class="modal-head">
      <h2>${id ? 'Editar Produto' : 'Cadastrar Novo Produto'}</h2>
      <button class="icon-btn" onclick="closeModal()">✕</button>
    </div>
    <form class="modal-body" onsubmit="saveProduct(event, ${id || 'null'})">
      <div class="card" style="background:var(--field);text-align:center;font-size:4rem;padding:15px">
        <div id="pePreviewEmoji">${p.emoji}</div>
        <div class="small muted">Ícone botânico / Foto do produto</div>
      </div>

      <div class="grid-2" style="margin-top:16px">
        <div class="field">
          <label>Nome do produto</label>
          <input id="peName" class="input" value="${escapeAttr(p.name)}" placeholder="Ex: Suculenta Jade" required>
        </div>
        <div class="field">
          <label>Categoria</label>
          <select id="peCat" class="input" onchange="updateEmojiCat(this.value)">
            <option value="plantas" ${p.category === 'plantas' ? 'selected' : ''}>Plantas</option>
            <option value="vasos" ${p.category === 'vasos' ? 'selected' : ''}>Vasos</option>
            <option value="insumos" ${p.category === 'insumos' ? 'selected' : ''}>Insumos</option>
            <option value="ferramentas" ${p.category === 'ferramentas' ? 'selected' : ''}>Ferramentas</option>
          </select>
        </div>
        <div class="field">
          <label>Preço de venda (R$)</label>
          <input id="pePrice" class="input" type="number" step="0.01" value="${p.price}" placeholder="0,00" required>
        </div>
        <div class="field">
          <label>Quantidade em Estoque</label>
          <input id="peStock" class="input" type="number" value="${p.stock}" required>
        </div>
      </div>

      <div class="field" style="margin-top:12px">
        <label>Descrição detalhada</label>
        <textarea id="peDesc" class="input" placeholder="Detalhes botânicos, tipo de folhagem, indicação de ambiente...">${p.description}</textarea>
      </div>

      <div class="field" style="margin-top:12px">
        <label>Orientações de cuidado</label>
        <input id="peCare" class="input" value="${escapeAttr(p.care || '')}" placeholder="Frequência de rega, sol pleno ou meia sombra...">
      </div>

      <label class="row" style="margin-top:14px;cursor:pointer">
        <span>
          <strong>Produto ativo para venda</strong>
          <div class="tiny muted">Se desativado, o produto não aparecerá nas buscas dos clientes</div>
        </span>
        <span style="margin-left:auto" class="switch">
          <input id="peActive" type="checkbox" ${p.active ? 'checked' : ''}>
          <span class="slider"></span>
        </span>
      </label>

      <div class="row" style="margin-top:20px;gap:10px">
        ${id ? `
          <button type="button" class="btn btn-outline" onclick="toggleProduct(${id})">
            ${p.active ? '⏸ Pausar' : '▶ Ativar'}
          </button>
          <button type="button" class="btn btn-danger" onclick="deleteProductItem(${id})">
            🗑 Excluir produto
          </button>
        ` : ''}
        <button class="btn btn-primary" style="margin-left:auto" type="submit">
          ${id ? 'Salvar alterações' : 'Publicar produto'}
        </button>
      </div>
    </form>
  `, true);
}

function updateEmojiCat(cat) {
  const map = { plantas: '🌿', vasos: '🏺', insumos: '🧺', ferramentas: '🧰' };
  const em = document.getElementById('pePreviewEmoji');
  if (em) em.textContent = map[cat] || '🌱';
}

function saveProduct(e, id) {
  e.preventDefault();
  const cat = document.getElementById('peCat').value;
  const emojiMap = { plantas: '🌿', vasos: '🏺', insumos: '🧺', ferramentas: '🧰' };

  const data = {
    name: document.getElementById('peName').value,
    category: cat,
    price: Number(document.getElementById('pePrice').value),
    stock: Number(document.getElementById('peStock').value),
    description: document.getElementById('peDesc').value,
    care: document.getElementById('peCare').value || 'Manter regas regulares conforme o substrato secar.',
    active: document.getElementById('peActive').checked
  };

  if (id) {
    Object.assign(productById(id), data);
    if (window.RaizAPI) {
      window.RaizAPI.vendedor.updateProduto(id, {
        nome: data.name,
        categoria: data.category,
        preco: data.price,
        estoque: data.stock,
        descricao: data.description,
        cuidados: data.care,
        ativo: data.active
      }).catch(() => {});
    }
  } else {
    const newProd = {
      id: Date.now(),
      seller: state.storeInfo.name,
      emoji: emojiMap[cat] || '🌱',
      tag: 'Novo',
      rating: 5.0,
      reviews: 1,
      size: 'Médio porte',
      fragile: cat !== 'insumos',
      ...data
    };
    state.products.push(newProd);
    if (window.RaizAPI) {
      window.RaizAPI.vendedor.criarProduto({
        nome: newProd.name,
        categoria: newProd.category,
        vendedor_nome: newProd.seller,
        preco: newProd.price,
        emoji: newProd.emoji,
        tag: newProd.tag,
        estoque: newProd.stock,
        ativo: newProd.active,
        descricao: newProd.description,
        cuidados: newProd.care,
        porte: newProd.size,
        fragil: newProd.fragile
      }).catch(() => {});
    }
  }

  setStorage('products', state.products);
  closeModal();
  renderPage();
  toast(id ? 'Produto atualizado com sucesso' : 'Novo produto publicado na vitrine');
}

function toggleProduct(id) {
  const p = productById(id);
  if (!p) return;
  p.active = !p.active;
  setStorage('products', state.products);
  if (window.RaizAPI) {
    window.RaizAPI.vendedor.toggleStatusProduto(id).catch(() => {});
  }
  closeModal();
  renderPage();
  toast(p.active ? 'Produto reativado na vitrine' : 'Produto pausado');
}

function deleteProductItem(id) {
  const p = productById(id);
  if (!p) return;
  state.products = state.products.filter(x => Number(x.id) !== Number(id));
  setStorage('products', state.products);
  if (window.RaizAPI) {
    window.RaizAPI.vendedor.deleteProduto(id).catch(() => {});
  }
  closeModal();
  renderPage();
  toast(`Produto "${p.name}" excluído do catálogo`);
}

function sellerOrdersPage() {
  const pendingCount = state.orders.filter(o => o.status === 'Pendente').length;
  const prepCount = state.orders.filter(o => o.status === 'Em preparo').length;
  const sentCount = state.orders.filter(o => o.status === 'Enviado').length;

  let filtered = state.orders;
  if (state.orderFilter === 'pendente') filtered = state.orders.filter(o => o.status === 'Pendente');
  if (state.orderFilter === 'preparo') filtered = state.orders.filter(o => o.status === 'Em preparo');

  return `
    <div class="page-title">
      <div>
        <h1>Gestão de Pedidos</h1>
        <p>Acompanhe pedidos recebidos, confirme a preparação e despache para os entregadores.</p>
      </div>
    </div>

    <div class="filter-line">
      <button class="chip ${state.orderFilter === 'todos' ? 'active' : ''}" onclick="filterOrders('todos')">
        Todos (${state.orders.length})
      </button>
      <button class="chip ${state.orderFilter === 'pendente' ? 'active' : ''}" onclick="filterOrders('pendente')">
        Pendentes (${pendingCount})
      </button>
      <button class="chip ${state.orderFilter === 'preparo' ? 'active' : ''}" onclick="filterOrders('preparo')">
        Em preparo (${prepCount})
      </button>
    </div>

    <div class="list">
      ${filtered.length ? filtered.map(o => `
        <div class="list-item clickable" onclick="openSellerOrder(${o.id})">
          <div class="thumb">#</div>
          <div class="list-main">
            <strong>#${o.id} • ${o.customer}</strong>
            <small>${o.items.reduce((a, b) => a + b.qty, 0)} item(ns) • ${money(o.total)} • ${o.date}</small>
          </div>
          ${statusBadge(o.status)}
          <span style="font-size:1.2rem;color:var(--muted)">›</span>
        </div>
      `).join('') : `
        <div class="empty">
          <div class="big">📦</div>
          Nenhum pedido nesta categoria.
        </div>
      `}
    </div>
  `;
}

function filterOrders(f) {
  state.orderFilter = f;
  renderPage();
}

function statusBadge(s) {
  const cls = s === 'Pendente' ? 'orange' : s === 'Em preparo' ? 'blue' : s === 'Enviado' ? 'purple' : s === 'Entregue' ? 'green' : 'gray';
  return `<span class="badge ${cls}">${s}</span>`;
}

function openSellerOrder(id) {
  const o = state.orders.find(x => x.id === id);
  if (!o) return;

  const nextAction = o.status === 'Pendente' ? 'Iniciar preparação' : o.status === 'Em preparo' ? 'Confirmar preparação e chamar entregador' : o.status === 'Enviado' ? 'Marcar como entregue' : '';

  openModal(`
    <div class="modal-head">
      <div>
        <h2>Pedido #${o.id}</h2>
        <div class="small muted">${o.date}</div>
      </div>
      <button class="icon-btn" onclick="closeModal()">✕</button>
    </div>
    <div class="modal-body">
      <div class="row space">
        <span>${statusBadge(o.status)}</span>
        <strong class="money" style="font-size:1.3rem">${money(o.total)}</strong>
      </div>

      <h3 style="margin:16px 0 8px">Itens do Pedido</h3>
      <div class="list">
        ${o.items.map(i => {
          const p = productById(i.productId);
          return `
            <div class="list-item">
              <div class="thumb">${p ? p.emoji : '📦'}</div>
              <div class="list-main">
                <strong>${p ? p.name : 'Item botânico'}</strong>
                <small>${i.qty} unidade(s)</small>
              </div>
              <strong>${p ? money(p.price * i.qty) : '—'}</strong>
            </div>
          `;
        }).join('')}
      </div>

      <div class="divider"></div>
      
      <h3>Dados para Entrega</h3>
      <div class="card soft">
        <strong>Cliente: ${o.customer}</strong>
        <div class="small muted" style="margin-top:4px">📍 ${o.address}</div>
      </div>

      ${nextAction ? `
        <button class="btn btn-primary btn-block" style="margin-top:18px" onclick="advanceSellerOrder(${o.id})">
          ${nextAction}
        </button>
      ` : `
        <div class="card soft" style="text-align:center;margin-top:16px">
          <span class="badge green">✓ Pedido Finalizado</span>
        </div>
      `}
    </div>
  `);
}

function advanceSellerOrder(id) {
  const o = state.orders.find(x => x.id === id);
  if (!o) return;

  const seq = ['Pendente', 'Em preparo', 'Enviado', 'Entregue'];
  const curIdx = seq.indexOf(o.status);
  if (curIdx < seq.length - 1) {
    o.status = seq[curIdx + 1];
    setStorage('orders', state.orders);

    // Se houver um pedido ativo do cliente associado a esse id, atualiza o status dele também!
    const clientOrder = getStorage('client_active_order', null);
    if (clientOrder && clientOrder.id === o.id) {
      clientOrder.status = o.status;
      clientOrder.step = curIdx + 1;
      setStorage('client_active_order', clientOrder);
    }

    // Sincroniza com PostgreSQL Online se configurado
    if (window.RaizDB && window.RaizDB.isConfigured()) {
      window.RaizDB.vendedor.atualizarStatus(o.id, o.status);
    }

    // Sincroniza com API REST Backend se ativa
    if (window.RaizAPI) {
      window.RaizAPI.vendedor.updateStatusPedido(o.id, o.status).catch(() => {});
    }

    closeModal();
    renderPage();
    toast(`Pedido #${o.id} atualizado para: ${o.status}`);
  }
}

function storePage() {
  const info = state.storeInfo;
  return `
    <div class="page-title" style="display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:12px">
      <div>
        <h1>Minha Loja</h1>
        <p>Gerencie informações comerciais, horário de atendimento e dados de contato.</p>
      </div>
      <a class="btn btn-outline" href="../login.html?role=vendedor" style="font-size:13px;padding:8px 14px">
        🔐 Alternar Conta / Fazer Login
      </a>
    </div>

    <div class="grid-2">
      <div class="card">
        <div style="text-align:center;padding:12px 0">
          <div style="font-size:5rem">🏪</div>
          <h2 style="margin:5px 0">${info.name}</h2>
          <p class="muted">${info.tagline}</p>
        </div>
        <div class="divider"></div>
        ${[
          ['✎', 'Editar perfil público da loja'],
          ['▣', 'Dados fiscais e CNPJ'],
          ['◷', 'Horários de funcionamento'],
          ['🚚', 'Políticas de entrega e retirada'],
          ['⚙', 'Configurações de notificações']
        ].map(x => `
          <button class="nav-btn" onclick="toast('${x[1]}: recurso de demonstração')" style="justify-content:space-between">
            <span class="row"><span class="icon">${x[0]}</span>${x[1]}</span>
            <span>›</span>
          </button>
        `).join('')}
      </div>

      <div class="card">
        <h3 style="margin-top:0">Editar Dados da Loja</h3>
        <div class="field">
          <label>Nome Comercial</label>
          <input class="input" id="storeName" value="${escapeAttr(info.name)}">
        </div>
        <div class="field" style="margin-top:12px">
          <label>Slogan da Loja</label>
          <input class="input" id="storeTagline" value="${escapeAttr(info.tagline)}">
        </div>
        <div class="field" style="margin-top:12px">
          <label>Descrição Institucional</label>
          <textarea class="input" id="storeDesc">${info.description}</textarea>
        </div>
        <div class="field" style="margin-top:12px">
          <label>Horário de Funcionamento</label>
          <input class="input" id="storeHours" value="${escapeAttr(info.hours)}">
        </div>
        <div class="field" style="margin-top:12px">
          <label>Endereço Físico</label>
          <input class="input" id="storeAddress" value="${escapeAttr(info.address)}">
        </div>
        <button class="btn btn-primary" style="margin-top:18px" onclick="saveStoreInfo()">
          Salvar alterações da loja
        </button>
      </div>
    </div>
  `;
}

function saveStoreInfo() {
  state.storeInfo = {
    name: document.getElementById('storeName').value,
    tagline: document.getElementById('storeTagline').value,
    description: document.getElementById('storeDesc').value,
    hours: document.getElementById('storeHours').value,
    address: document.getElementById('storeAddress').value
  };
  setStorage('store_info', state.storeInfo);
  toast('Informações da loja atualizadas com sucesso');
  renderApp();
}

function statsPage() {
  const vals = [45, 62, 88, 55, 105, 76, 120, 91, 68, 132, 112, 96];
  return `
    <div class="page-title">
      <div>
        <h1>Estatísticas de Vendas</h1>
        <p>Métricas consolidadas de vendas, volume de pedidos e taxa de conversão.</p>
      </div>
      <select class="input" style="width:170px">
        <option>Últimos 30 dias</option>
        <option>Últimos 7 dias</option>
        <option>Este ano</option>
      </select>
    </div>

    <div class="grid-3">
      <div class="card metric">
        <div class="label">Total de Vendas</div>
        <div class="value">R$ 1.250,00</div>
        <div class="trend">↑ 12% vs. mês passado</div>
      </div>
      <div class="card metric">
        <div class="label">Pedidos Faturados</div>
        <div class="value">${state.orders.length + 15}</div>
        <div class="trend">↑ 8% novos compradores</div>
      </div>
      <div class="card metric">
        <div class="label">Visualizações de Produtos</div>
        <div class="value">1.430</div>
        <div class="trend">↑ 24% engajamento</div>
      </div>
    </div>

    <div class="card" style="margin-top:18px">
      <div class="row space">
        <h3 style="margin:0">Vendas Diárias no Período</h3>
        <span class="small muted">Valores em R$</span>
      </div>
      <div class="stat-bars">
        ${vals.map((v, i) => `
          <div class="bar-col" title="Dia ${i + 1}: R$ ${(v * 12.5).toFixed(2)}">
            <div class="bar" style="height:${v}px"></div>
            <span>${i + 1}/09</span>
          </div>
        `).join('')}
      </div>
    </div>
  `;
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
  window.RaizDB.renderDbStatusUI('App do Vendedor');
  if (window.RaizDB.isConfigured()) {
    window.RaizDB.vendedor.getPedidos().then(dbOrders => {
      if (dbOrders && dbOrders.length) {
        state.orders = dbOrders;
        setStorage('orders', dbOrders);
        renderApp();
      }
    });
  }
}

window.addEventListener('raiz:auth-changed', () => {
  renderApp();
});


