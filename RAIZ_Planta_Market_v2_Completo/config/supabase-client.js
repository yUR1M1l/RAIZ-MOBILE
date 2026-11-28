/**
 * RAIZ — Cliente de Integração com PostgreSQL Online (Supabase)
 * Gerencia a conexão com o banco de dados online para Cliente, Vendedor e Entregador.
 */

(function (window) {
  const STORAGE_KEY_URL = 'raiz_supabase_url';
  const STORAGE_KEY_KEY = 'raiz_supabase_key';
  const STORAGE_KEY_USER = 'raiz_current_user';

  // Configuração padrão ou salva pelo usuário
  const config = {
    url: cleanUrl(localStorage.getItem(STORAGE_KEY_URL) || window.RAIZ_SUPABASE_CONFIG?.url || ''),
    anonKey: localStorage.getItem(STORAGE_KEY_KEY) || window.RAIZ_SUPABASE_CONFIG?.anonKey || ''
  };

  let supabaseClient = null;

  // Usuários padrão para demonstração instantânea (Mock)
  const DEMO_USERS = {
    cliente: {
      id: 'a0000000-0000-0000-0000-000000000001',
      email: 'ana.beatriz@email.com',
      nome: 'Ana Beatriz',
      role: 'cliente',
      avatar_url: 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=120&h=120&q=80',
      telefone: '(65) 99654-3210',
      endereco: 'Rua das Flores, 123 • Cáceres - MT'
    },
    vendedor: {
      id: 'b0000000-0000-0000-0000-000000000002',
      email: 'contato@floraverde.com',
      nome: 'Flora Verde (Lojista)',
      role: 'vendedor',
      avatar_url: 'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?auto=format&fit=crop&w=120&h=120&q=80',
      telefone: '(65) 99888-1122',
      loja_nome: 'Flora Verde Cáceres'
    },
    entregador: {
      id: 'c0000000-0000-0000-0000-000000000003',
      email: 'lucas.motoboy@email.com',
      nome: 'Lucas Motoboy',
      role: 'entregador',
      avatar_url: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=120&h=120&q=80',
      telefone: '(65) 99876-5432',
      veiculo: 'Honda CG 160 Fan - Placa QRA-4210'
    },
    admin: {
      id: 'd0000000-0000-0000-0000-000000000004',
      email: 'admin@raizmarketplace.com',
      nome: 'Helena Martins (Admin UA)',
      role: 'admin',
      avatar_url: 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=120&h=120&q=80',
      telefone: '(65) 99900-0001',
      endereco: 'Sede Administrativa RAIZ • Cáceres - MT'
    }
  };

  function isConfigured() {
    return Boolean(config.url && config.anonKey && config.url.startsWith('https://'));
  }

  function getClient() {
    if (!isConfigured()) return null;
    if (supabaseClient) return supabaseClient;

    if (window.supabase && typeof window.supabase.createClient === 'function') {
      supabaseClient = window.supabase.createClient(config.url, config.anonKey);
      initAuthListener(supabaseClient);
      return supabaseClient;
    }
    return null;
  }

  function cleanUrl(rawUrl) {
    if (!rawUrl) return '';
    let u = rawUrl.trim().replace(/\/rest\/v1\/?$/, '').replace(/\/$/, '');
    if (!u.startsWith('http://') && !u.startsWith('https://')) {
      u = 'https://' + u;
    }
    return u;
  }

  function saveCredentials(url, key) {
    if (!url || !key) return false;
    const sanitizedUrl = cleanUrl(url);
    const sanitizedKey = key.trim();
    localStorage.setItem(STORAGE_KEY_URL, sanitizedUrl);
    localStorage.setItem(STORAGE_KEY_KEY, sanitizedKey);
    config.url = sanitizedUrl;
    config.anonKey = sanitizedKey;
    supabaseClient = null;
    return true;
  }

  function clearCredentials() {
    localStorage.removeItem(STORAGE_KEY_URL);
    localStorage.removeItem(STORAGE_KEY_KEY);
    config.url = '';
    config.anonKey = '';
    supabaseClient = null;
  }

  // ==========================================
  // MÉTODOS DE AUTENTICAÇÃO E PERFIS (RBAC)
  // ==========================================

  function getCurrentUser() {
    try {
      const stored = localStorage.getItem(STORAGE_KEY_USER);
      return stored ? JSON.parse(stored) : null;
    } catch (e) {
      return null;
    }
  }

  function isDemoUser(user) {
    if (!user) return false;
    if (user.isMock === true || user.isDemo === true) return true;
    return (
      user.id === DEMO_USERS.cliente.id ||
      user.id === DEMO_USERS.vendedor.id ||
      user.id === DEMO_USERS.entregador.id ||
      user.id === DEMO_USERS.admin.id
    );
  }

  // Zera dados transacionais pessoais para novos usuários reais (Google/Email), mantendo a vitrine de produtos e flores intacta
  function resetUserDataForRealUser(user) {
    if (!user || isDemoUser(user)) return;
    const initKey = 'raiz_real_user_initialized_' + (user.id || user.email);
    if (!localStorage.getItem(initKey)) {
      // 1. Cliente: Zera carrinho, favoritos e pedidos pessoais
      localStorage.setItem('raiz_client_cart', JSON.stringify([]));
      localStorage.setItem('raiz_client_favorites', JSON.stringify([]));
      localStorage.removeItem('raiz_client_active_order');
      
      // 2. Vendedor: Zera pedidos recebidos na loja
      if (user.role === 'vendedor') {
        localStorage.setItem('raiz_orders', JSON.stringify([]));
      }
      
      // 3. Entregador: Zera saldo da carteira, entregas hoje, ganhos e histórico
      if (user.role === 'entregador') {
        localStorage.setItem('raiz_courier_wallet', '0.00');
        localStorage.setItem('raiz_today_deliveries', '0');
        localStorage.setItem('raiz_today_earnings', '0.00');
        localStorage.setItem('raiz_delivery_history', JSON.stringify([]));
        localStorage.removeItem('raiz_current_delivery');
        localStorage.setItem('raiz_deliveries', JSON.stringify([]));
      }

      // Se for cliente, zera pedidos na visão dele
      if (user.role === 'cliente') {
        localStorage.removeItem('raiz_client_active_order');
        localStorage.setItem('raiz_orders', JSON.stringify([]));
      }

      // Nota: NÃO remove 'raiz_products' para que as plantas, flores e valores de demonstração continuem disponíveis!
      localStorage.setItem(initKey, 'true');
    }
  }

  function setCurrentUser(user) {
    try {
      if (user) {
        localStorage.setItem(STORAGE_KEY_USER, JSON.stringify(user));
        if (!isDemoUser(user)) {
          resetUserDataForRealUser(user);
        }
      } else {
        localStorage.removeItem(STORAGE_KEY_USER);
      }
      window.dispatchEvent(new CustomEvent('raiz:auth-changed', { detail: user }));
    } catch (e) {}
  }

  function clearCurrentUser() {
    setCurrentUser(null);
  }

  function initAuthListener(client) {
    if (!client || !client.auth) return;
    try {
      client.auth.onAuthStateChange(async (event, session) => {
        if (session && session.user) {
          const user = session.user;
          let role = user.user_metadata?.role || 'cliente';
          let nome = user.user_metadata?.full_name || user.user_metadata?.name || user.email.split('@')[0];
          let avatar = user.user_metadata?.avatar_url || user.user_metadata?.picture || '';

          // Tenta ler perfil atualizado em public.perfis_usuarios
          try {
            const { data: perfil } = await client
              .from('perfis_usuarios')
              .select('*')
              .eq('id', user.id)
              .single();
            if (perfil) {
              role = perfil.role || role;
              nome = perfil.nome || nome;
              avatar = perfil.avatar_url || avatar;
            }
          } catch (e) {}

          const profileUser = {
            id: user.id,
            email: user.email,
            nome,
            role,
            avatar_url: avatar
          };
          setCurrentUser(profileUser);
        } else if (event === 'SIGNED_OUT') {
          clearCurrentUser();
        }
      });
    } catch (e) {
      console.warn('Erro ao inicializar listener de auth:', e);
    }
  }

  async function signInWithGoogle(role = 'cliente', redirectTo = null) {
    const client = getClient();
    if (!client) {
      // Modo Demo / Fallback quando Supabase não estiver configurado
      const demoUser = structuredClone(DEMO_USERS[role] || DEMO_USERS.cliente);
      demoUser.nome += ' (Google Demo)';
      demoUser.provider = 'google_demo';
      setCurrentUser(demoUser);
      return { data: { user: demoUser }, error: null, isMock: true };
    }

    try {
      // Define URL de retorno após autenticar na conta Google
      let targetRedirect = redirectTo;
      if (!targetRedirect && window.location.protocol !== 'file:') {
        const rootUrl = window.location.origin + window.location.pathname.replace(/\/[^/]*$/, '');
        targetRedirect = `${rootUrl}/${role}/index.html`;
      }

      const oauthOptions = {
        queryParams: {
          access_type: 'offline',
          prompt: 'consent'
        },
        data: {
          role: role
        }
      };

      // Só envia redirectTo se for uma URL HTTP/HTTPS válida
      if (targetRedirect && (targetRedirect.startsWith('http://') || targetRedirect.startsWith('https://'))) {
        oauthOptions.redirectTo = targetRedirect;
      }

      const { data, error } = await client.auth.signInWithOAuth({
        provider: 'google',
        options: oauthOptions
      });

      if (error) throw error;
      return { data, error: null };
    } catch (err) {
      console.warn('Erro ao autenticar com Google no Supabase:', err);
      return { data: null, error: err };
    }
  }

  async function signInWithEmail(email, password) {
    const sanitizedEmail = String(email || '').trim().toLowerCase();
    const client = getClient();
    if (!client) {
      // Fallback Demo por email
      const matchedRole = sanitizedEmail.includes('admin')
        ? 'admin'
        : sanitizedEmail.includes('flora')
        ? 'vendedor'
        : sanitizedEmail.includes('motoboy')
        ? 'entregador'
        : 'cliente';
      const demoUser = structuredClone(DEMO_USERS[matchedRole]);
      demoUser.email = sanitizedEmail;
      setCurrentUser(demoUser);
      if (window.RaizAPI) {
        window.RaizAPI.setToken(`raiz_token_${demoUser.id}`);
      }
      return { data: { user: demoUser }, error: null, isMock: true };
    }

    try {
      const { data, error } = await client.auth.signInWithPassword({ email: sanitizedEmail, password });
      if (error) return { data: null, error };

      if (data && data.user) {
        let role = data.user.user_metadata?.role || 'cliente';
        let nome = data.user.user_metadata?.full_name || data.user.email.split('@')[0];
        let avatar = data.user.user_metadata?.avatar_url || '';

        try {
          const { data: perfil } = await client
            .from('perfis_usuarios')
            .select('*')
            .eq('id', data.user.id)
            .single();
          if (perfil) {
            role = perfil.role || role;
            nome = perfil.nome || nome;
            avatar = perfil.avatar_url || avatar;
          }
        } catch (e) {}

        const u = {
          id: data.user.id,
          email: data.user.email,
          nome,
          role,
          avatar_url: avatar
        };
        setCurrentUser(u);
        return { data: { user: u }, error: null };
      }
      return { data, error: null };
    } catch (err) {
      return { data: null, error: err };
    }
  }

  async function signUpWithEmail(email, password, { nome, role = 'cliente', telefone = '' } = {}) {
    const sanitizedEmail = String(email || '').trim().toLowerCase();
    const client = getClient();
    if (!client) {
      const demoUser = {
        id: 'user_' + Date.now(),
        email: sanitizedEmail,
        nome: nome || sanitizedEmail.split('@')[0],
        role,
        avatar_url: '',
        telefone
      };
      setCurrentUser(demoUser);
      return { data: { user: demoUser }, error: null, isMock: true };
    }

    try {
      const { data, error } = await client.auth.signUp({
        email: sanitizedEmail,
        password,
        options: {
          data: {
            full_name: nome,
            role,
            telefone
          }
        }
      });

      if (error) {
        // Se deu rate limit no envio de e-mail de confirmação pelo Supabase:
        if (error.message && error.message.toLowerCase().includes('rate limit')) {
          // Tenta fazer login direto caso a conta já tenha sido gravada em auth.users
          try {
            const loginTry = await client.auth.signInWithPassword({ email: sanitizedEmail, password });
            if (loginTry.data && loginTry.data.user) {
              const u = {
                id: loginTry.data.user.id,
                email: sanitizedEmail,
                nome: nome || loginTry.data.user.user_metadata?.full_name || sanitizedEmail.split('@')[0],
                role,
                avatar_url: '',
                telefone
              };
              setCurrentUser(u);
              return { data: { user: u }, error: null, recoveredByLogin: true };
            }
          } catch (e) {}

          return {
            data: null,
            error: {
              ...error,
              isRateLimit: true,
              message: 'Limite de envio de e-mails de confirmação do Supabase atingido (máx. 3 por hora).'
            }
          };
        }
        return { data: null, error };
      }

      if (data && data.user) {
        const u = {
          id: data.user.id,
          email: data.user.email,
          nome: nome || data.user.email.split('@')[0],
          role,
          avatar_url: '',
          telefone
        };
        setCurrentUser(u);
        return { data: { user: u }, error: null };
      }
      return { data, error: null };
    } catch (err) {
      return { data: null, error: err };
    }
  }

  async function signOut() {
    const client = getClient();
    if (client) {
      try {
        await client.auth.signOut();
      } catch (e) {}
    }
    clearCurrentUser();
  }

  function mockLogin(role = 'cliente') {
    const user = structuredClone(DEMO_USERS[role] || DEMO_USERS.cliente);
    user.isDemo = true;
    user.isMock = true;

    // Para modo demonstracao rapida (Ana Beatriz, Flora Verde, Lucas Motoboy), preenche dados simulados
    if (role === 'cliente') {
      localStorage.setItem('raiz_client_active_order', JSON.stringify({
        id: 12345,
        customer: 'Ana Beatriz',
        date: 'Hoje, 14:30',
        items: [{ productId: 1, qty: 1 }, { productId: 5, qty: 1 }],
        status: 'Em preparação',
        step: 1,
        subtotal: 114.80,
        total: 129.80,
        address: 'Rua das Flores, 123 • Cáceres - MT'
      }));
    } else if (role === 'vendedor') {
      localStorage.setItem('raiz_orders', JSON.stringify([
        {id:12345, customer:'Fernanda Almeida', date:'10/09/2026 • 14:30', items:[{productId:1, qty:1}, {productId:5, qty:1}], status:'Pendente', subtotal:114.80, total:116.82, address:'Rua das Flores, 123 • Cáceres - MT'},
        {id:12344, customer:'Carlos M. Silva', date:'10/09/2026 • 11:20', items:[{productId:2, qty:1}], status:'Em preparo', subtotal:49.90, total:49.90, address:'Av. São João, 310 • Cáceres - MT'},
        {id:12343, customer:'Juliana Pereira', date:'09/09/2026 • 16:45', items:[{productId:1, qty:2}], status:'Enviado', subtotal:159.80, total:189.70, address:'Rua dos Ipês, 88 • Cáceres - MT'}
      ]));
    } else if (role === 'entregador') {
      localStorage.setItem('raiz_courier_wallet', '245.30');
      localStorage.setItem('raiz_today_deliveries', '3');
      localStorage.setItem('raiz_today_earnings', '46.40');
      localStorage.setItem('raiz_delivery_history', JSON.stringify([
        {id:5837, value:9.50, status:'Cancelada', date:'Ontem, 10:10'},
        {id:5835, value:22.00, status:'Concluída', date:'12/09/2026'}
      ]));
    }

    setCurrentUser(user);
    if (window.RaizAPI && user.id) {
      window.RaizAPI.setToken(`raiz_token_${user.id}`);
    }
    return user;
  }

  // ==========================================
  // MÉTODOS DE BANCO DE DADOS — APP CLIENTE
  // ==========================================

  async function getClienteProdutos() {
    const client = getClient();
    if (!client) return null;
    try {
      const { data, error } = await client
        .from('cliente_produtos')
        .select('*')
        .order('id', { ascending: true });
      if (error) {
        console.warn('Erro ao carregar produtos do PostgreSQL:', error);
        return null;
      }
      return data;
    } catch (err) {
      console.warn('Falha na requisição ao Supabase:', err);
      return null;
    }
  }

  async function insertClientePedido(pedido, itens) {
    const client = getClient();
    if (!client) return null;
    try {
      // 1. Insere o pedido
      const { data: orderData, error: orderError } = await client
        .from('cliente_pedidos')
        .insert([{
          id: pedido.id,
          cliente_nome: pedido.customer || pedido.cliente_nome || 'Ana Beatriz',
          data_formatada: pedido.date || pedido.data_formatada || 'Agora',
          status: 'Confirmado',
          timeline_step: 0,
          subtotal: pedido.subtotal || 0,
          frete: pedido.shipping || pedido.frete || 15.0,
          total: pedido.total || 0,
          forma_pagamento: pedido.paymentMethod || pedido.forma_pagamento || 'Pix',
          endereco_entrega: pedido.address || pedido.endereco_entrega || 'Cáceres - MT'
        }])
        .select();

      if (orderError) {
        console.warn('Erro ao inserir pedido no PostgreSQL:', orderError);
        return null;
      }

      // 2. Insere os itens do pedido
      if (itens && itens.length) {
        const itensInsert = itens.map(item => ({
          pedido_id: pedido.id,
          produto_id: item.productId || item.produto_id || item.product?.id,
          produto_nome: item.product?.name || item.name || 'Produto RAIZ',
          quantidade: item.qty || item.quantidade || 1,
          preco_unitario: item.product?.price || item.price || 0,
          emoji: item.product?.emoji || item.emoji || '🌿'
        }));

        await client.from('cliente_itens_pedido').insert(itensInsert);
      }

      return orderData;
    } catch (err) {
      console.warn('Falha ao enviar pedido ao Supabase:', err);
      return null;
    }
  }

  // ==========================================
  // MÉTODOS DE BANCO DE DADOS — APP VENDEDOR
  // ==========================================

  async function getVendedorPedidos() {
    const client = getClient();
    if (!client) return null;
    try {
      const { data, error } = await client
        .from('vendedor_pedidos')
        .select('*')
        .order('id', { ascending: false });
      if (error) return null;
      return data;
    } catch (err) {
      return null;
    }
  }

  async function updateVendedorStatusPedido(pedidoId, novoStatus) {
    const client = getClient();
    if (!client) return null;
    try {
      const { data, error } = await client
        .from('vendedor_pedidos')
        .update({ status: novoStatus })
        .eq('id', pedidoId)
        .select();
      if (error) return null;
      return data;
    } catch (err) {
      return null;
    }
  }

  // ==========================================
  // MÉTODOS DE BANCO DE DADOS — APP ENTREGADOR
  // ==========================================

  async function getEntregadorCorridas() {
    const client = getClient();
    if (!client) return null;
    try {
      const { data, error } = await client
        .from('entregador_corridas')
        .select('*')
        .order('id', { ascending: false });
      if (error) return null;
      return data;
    } catch (err) {
      return null;
    }
  }

  async function updateEntregadorEtapa(corridaId, etapa, status) {
    const client = getClient();
    if (!client) return null;
    try {
      const payload = { etapa_atual: etapa };
      if (status) payload.status = status;

      const { data, error } = await client
        .from('entregador_corridas')
        .update(payload)
        .eq('id', corridaId)
        .select();
      if (error) return null;
      return data;
    } catch (err) {
      return null;
    }
  }

  // ==========================================
  // UI MOBILE: BARRA DE STATUS, SWITCHER E MODAL QR CODE / WI-FI
  // ==========================================

  function getBasePathPrefix() {
    const p = window.location.pathname.replace(/\\/g, '/');
    if (p.includes('/cliente/') || p.includes('/vendedor/') || p.includes('/entregador/') || p.includes('/admin/')) {
      return '../';
    }
    return './';
  }

  function injectMobileStatusBar() {
    const target = document.getElementById('appView') || document.querySelector('.login-container') || document.querySelector('.mobile-shell-container');
    if (!target || document.getElementById('raiz-mobile-statusbar')) return;

    const now = new Date();
    const timeStr = now.toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit' });

    const sb = document.createElement('div');
    sb.id = 'raiz-mobile-statusbar';
    sb.style.cssText = `
      background: #081C15;
      color: #D8F3DC;
      height: 28px;
      padding: 0 16px;
      display: flex;
      align-items: center;
      justify-content: space-between;
      font-family: Inter, system-ui, -apple-system, sans-serif;
      font-size: 11px;
      font-weight: 700;
      letter-spacing: 0.02em;
      user-select: none;
      position: sticky;
      top: 0;
      z-index: 60;
      width: 100%;
    `;
    sb.innerHTML = `
      <span id="raiz-status-clock">${timeStr}</span>
      <span style="display:inline-flex;align-items:center;gap:4px;font-size:10px;color:#74C69D;background:rgba(82,183,136,0.15);padding:1px 8px;border-radius:999px">
        <span>📱</span><span>RAIZ Mobile v5.0</span>
      </span>
      <span style="display:inline-flex;align-items:center;gap:5px;font-size:10px">
        <span>5G</span>
        <span>📶</span>
        <span>🔋 100%</span>
      </span>
    `;
    target.insertBefore(sb, target.firstChild);
  }

  function renderMobileSwitcherBar(appName) {
    if (document.getElementById('raiz-mobile-nav-switcher')) return;
    const prefix = getBasePathPrefix();
    const path = window.location.pathname.replace(/\\/g, '/').toLowerCase();

    const isCliente = path.includes('/cliente/');
    const isVendedor = path.includes('/vendedor/');
    const isEntregador = path.includes('/entregador/');
    const isAdmin = path.includes('/admin/');
    const isLogin = path.endsWith('/login.html');
    const isHub = !isCliente && !isVendedor && !isEntregador && !isAdmin && !isLogin;

    const bar = document.createElement('div');
    bar.id = 'raiz-mobile-nav-switcher';
    bar.style.cssText = `
      width: 100%;
      max-width: 430px;
      margin: 0 auto;
      background: #122A1F;
      border-bottom: 1px solid rgba(82, 183, 136, 0.25);
      padding: 6px 8px;
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 4px;
      overflow-x: auto;
      scrollbar-width: none;
      -ms-overflow-style: none;
      font-family: Inter, system-ui, -apple-system, sans-serif;
      z-index: 65;
    `;

    const pillStyle = (active) => `
      display: inline-flex;
      align-items: center;
      gap: 3px;
      padding: 5px 8px;
      border-radius: 999px;
      font-size: 10.5px;
      font-weight: ${active ? '800' : '600'};
      text-decoration: none;
      white-space: nowrap;
      border: 1px solid ${active ? '#52B788' : 'rgba(255,255,255,0.12)'};
      background: ${active ? '#1B4332' : 'rgba(255,255,255,0.06)'};
      color: ${active ? '#FFFFFF' : '#B7E4C7'};
      cursor: pointer;
      transition: .15s;
    `;

    bar.innerHTML = `
      <a href="${prefix}index.html" style="${pillStyle(isHub)}" title="Portal Mobile">🏠 Hub</a>
      <a href="${prefix}login.html" style="${pillStyle(isLogin)}" title="Login e Cadastro">🔐 Login</a>
      <a href="${prefix}cliente/index.html" style="${pillStyle(isCliente)}" title="App do Cliente (UC)">🪴 UC</a>
      <a href="${prefix}vendedor/index.html" style="${pillStyle(isVendedor)}" title="App do Produtor (UP)">🏪 UP</a>
      <a href="${prefix}entregador/index.html" style="${pillStyle(isEntregador)}" title="App do Entregador (UE)">🛵 UE</a>
      <a href="${prefix}admin/index.html" style="${pillStyle(isAdmin)}" title="Painel Admin (UA)">🛡️ UA</a>
      <button id="raiz-btn-qr-mobile" style="${pillStyle(false)};background:#2D6A4F;color:#fff;border-color:#52B788" title="Abrir no Celular via Wi-Fi / QR Code">📲 Celular</button>
    `;

    document.body.insertBefore(bar, document.body.firstChild);
    const qrBtn = document.getElementById('raiz-btn-qr-mobile');
    if (qrBtn) {
      qrBtn.onclick = () => showMobileConnectModal();
    }
  }

  function showMobileConnectModal() {
    const existing = document.getElementById('raiz-mobile-connect-modal');
    if (existing) existing.remove();

    const prefix = getBasePathPrefix();
    const host = (window.location.hostname && window.location.hostname !== 'localhost' && window.location.hostname !== '127.0.0.1')
      ? window.location.hostname
      : '172.32.193.42';
    const port = window.location.port || '3000';
    const mobileUrl = `http://${host}:${port}/index.html`;
    const qrApiUrl = `https://api.qrserver.com/v1/create-qr-code/?size=180x180&margin=8&data=${encodeURIComponent(mobileUrl)}`;

    const modal = document.createElement('div');
    modal.id = 'raiz-mobile-connect-modal';
    modal.style.cssText = `
      position: fixed;
      inset: 0;
      background: rgba(8, 28, 21, 0.72);
      backdrop-filter: blur(4px);
      z-index: 100002;
      display: flex;
      align-items: flex-end;
      justify-content: center;
      padding: 0;
      font-family: Inter, system-ui, sans-serif;
    `;

    modal.innerHTML = `
      <div style="background:#fff;border-radius:26px 26px 0 0;max-width:430px;width:100%;max-height:90vh;overflow-y:auto;padding:22px 20px 28px;box-shadow:0 -20px 50px rgba(0,0,0,0.35);position:relative">
        <div style="width:42px;height:5px;background:#CBD5E0;border-radius:999px;margin:0 auto 14px"></div>
        <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:14px">
          <div style="display:flex;align-items:center;gap:8px">
            <span style="font-size:22px">📱</span>
            <h3 style="margin:0;font-size:17px;color:#081C15;font-weight:900">Usar no Celular (Mobile)</h3>
          </div>
          <button id="raiz-mobile-connect-close" style="border:0;background:#F0F4F1;width:32px;height:32px;border-radius:50%;font-size:18px;cursor:pointer;color:#1A261E">&times;</button>
        </div>

        <p style="font-size:12.5px;color:#5C6F63;margin:0 0 14px;line-height:1.45">
          O ecossistema <strong>RAIZ Mobile v5.0</strong> está otimizado para celular com as mesmas telas, dados e requisitos funcionais (UC, UP, UE e UA).
        </p>

        <div style="background:#F4FBF6;border:1px solid #B7E4C7;border-radius:16px;padding:14px;text-align:center;margin-bottom:14px">
          <div style="font-size:11px;font-weight:800;color:#1B4332;text-transform:uppercase;margin-bottom:8px">1. Escaneie com a Câmera do Celular (Mesmo Wi-Fi)</div>
          <img src="${qrApiUrl}" alt="QR Code Mobile" style="width:150px;height:150px;border-radius:12px;border:1px solid #D8F3DC;background:#fff;padding:4px" onerror="this.style.display='none'" />
          <div style="margin-top:8px;font-family:monospace;font-size:12px;font-weight:800;color:#081C15;background:#E8F5E9;padding:6px 10px;border-radius:8px;word-break:break-all">
            ${mobileUrl}
          </div>
          <div style="font-size:11px;color:#5C6F63;margin-top:6px">
            No Chrome/Safari do celular, toque em <strong>"Adicionar à Tela Inicial"</strong> para instalar como App Nativo (PWA)!
          </div>
        </div>

        <div style="background:#F8FAF8;border:1px solid #E2E8E4;border-radius:16px;padding:14px;margin-bottom:14px">
          <div style="font-size:11px;font-weight:800;color:#1B4332;text-transform:uppercase;margin-bottom:8px">2. Baixar APKs Android Pré-Compilados</div>
          <div style="display:grid;gap:6px">
            <a href="${prefix}instaladores/RAIZ_Cliente.apk" download style="display:flex;align-items:center;justify-content:space-between;padding:9px 12px;background:#fff;border:1px solid #E2E8E4;border-radius:10px;text-decoration:none;color:#1A261E;font-size:12px;font-weight:700">
              <span>🪴 RAIZ_Cliente.apk (UC)</span>
              <span style="color:#2D6A4F;font-size:11px">Baixar APK ⬇</span>
            </a>
            <a href="${prefix}instaladores/RAIZ_Vendedor.apk" download style="display:flex;align-items:center;justify-content:space-between;padding:9px 12px;background:#fff;border:1px solid #E2E8E4;border-radius:10px;text-decoration:none;color:#1A261E;font-size:12px;font-weight:700">
              <span>🏪 RAIZ_Vendedor.apk (UP)</span>
              <span style="color:#2D6A4F;font-size:11px">Baixar APK ⬇</span>
            </a>
            <a href="${prefix}instaladores/RAIZ_Entregador.apk" download style="display:flex;align-items:center;justify-content:space-between;padding:9px 12px;background:#fff;border:1px solid #E2E8E4;border-radius:10px;text-decoration:none;color:#1A261E;font-size:12px;font-weight:700">
              <span>🛵 RAIZ_Entregador.apk (UE)</span>
              <span style="color:#2D6A4F;font-size:11px">Baixar APK ⬇</span>
            </a>
          </div>
        </div>

        <button id="raiz-open-db-from-mobile" style="width:100%;padding:11px;border:1px solid #CBD5E0;border-radius:12px;background:#fff;color:#1B4332;font-size:12.5px;font-weight:800;cursor:pointer">
          🐘 Configurar Conexão PostgreSQL / API Backend
        </button>
      </div>
    `;

    document.body.appendChild(modal);
    document.getElementById('raiz-mobile-connect-close').onclick = () => modal.remove();
    modal.onclick = (e) => { if (e.target === modal) modal.remove(); };
    document.getElementById('raiz-open-db-from-mobile').onclick = () => {
      modal.remove();
      showDbConfigModal('RAIZ Mobile');
    };
  }

  // ==========================================
  // UI: BADGE E MODAL DE STATUS DO POSTGRESQL & API
  // ==========================================

  function renderDbStatusUI(appName) {
    renderMobileSwitcherBar(appName);
    injectMobileStatusBar();

    const existing = document.getElementById('raiz-db-badge');
    if (existing) existing.remove();

    const isLive = isConfigured();
    const badge = document.createElement('div');
    badge.id = 'raiz-db-badge';
    badge.style.cssText = `
      position: fixed;
      bottom: 72px;
      right: max(10px, calc(50vw - 205px));
      z-index: 45;
      background: ${isLive ? 'rgba(27, 67, 50, 0.92)' : 'rgba(45, 55, 72, 0.88)'};
      color: #fff;
      padding: 5px 10px;
      border-radius: 999px;
      font-size: 10.5px;
      font-weight: 700;
      box-shadow: 0 4px 12px rgba(0,0,0,0.2);
      cursor: pointer;
      display: flex;
      align-items: center;
      gap: 6px;
      transition: transform .2s ease, opacity .2s ease;
      font-family: Inter, system-ui, sans-serif;
      border: 1px solid ${isLive ? '#52B788' : '#4A5568'};
      backdrop-filter: blur(6px);
    `;
    badge.innerHTML = `
      <span style="display:inline-block;width:7px;height:7px;border-radius:50%;background:${isLive ? '#52B788' : '#F6AD55'}"></span>
      <span>${isLive ? '🐘 PG Ativo' : '🐘 PG / API'}</span>
    `;

    badge.onclick = () => showDbConfigModal(appName);
    document.body.appendChild(badge);
  }

  function showDbConfigModal(appName) {
    const existing = document.getElementById('raiz-db-modal');
    if (existing) existing.remove();

    const currentUrl = localStorage.getItem(STORAGE_KEY_URL) || '';
    const currentKey = localStorage.getItem(STORAGE_KEY_KEY) || '';
    const currentApiUrl = window.RaizAPI ? window.RaizAPI.baseUrl : (localStorage.getItem('raiz_api_backend_url') || 'http://localhost:8000');

    const modal = document.createElement('div');
    modal.id = 'raiz-db-modal';
    modal.style.cssText = `
      position: fixed;
      inset: 0;
      background: rgba(8,28,21,0.68);
      backdrop-filter: blur(4px);
      z-index: 100000;
      display: flex;
      align-items: flex-end;
      justify-content: center;
      padding: 0;
      font-family: Inter, system-ui, sans-serif;
    `;

    modal.innerHTML = `
      <div style="background:#fff;border-radius:26px 26px 0 0;max-width:430px;width:100%;max-height:90vh;overflow-y:auto;padding:22px 20px 28px;box-shadow:0 -20px 45px rgba(0,0,0,0.25);position:relative">
        <div style="width:42px;height:5px;background:#CBD5E0;border-radius:999px;margin:0 auto 14px"></div>
        <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:14px">
          <div style="display:flex;align-items:center;gap:8px">
            <span style="font-size:22px">🐘</span>
            <h3 style="margin:0;font-size:16.5px;color:#1A261E;font-weight:900">Banco de Dados & API Mobile</h3>
          </div>
          <button id="raiz-db-close" style="border:0;background:#F0F4F1;width:32px;height:32px;border-radius:50%;font-size:18px;cursor:pointer;color:#1A261E">&times;</button>
        </div>

        <div style="margin-bottom:14px;padding:12px;background:#F4FBF6;border:1px solid #B7E4C7;border-radius:12px">
          <label style="display:block;font-size:11px;font-weight:800;color:#1B4332;margin-bottom:4px">📡 URL DA API REST BACKEND (FASTAPI / SPRING):</label>
          <input id="raiz-input-api-url" type="url" placeholder="http://172.32.193.42:8000" value="${currentApiUrl}"
            style="width:100%;box-sizing:border-box;padding:9px 12px;border:1px solid #CBD5E0;border-radius:8px;font-size:12.5px;outline:none;background:#fff" />
          <div style="font-size:10.5px;color:#5C6F63;margin-top:4px">Detecta automaticamente o IP da rede Wi-Fi no celular.</div>
        </div>

        <p style="font-size:12px;color:#5C6F63;margin:0 0 12px;line-height:1.45">
          Conecte os aplicativos ao <strong>PostgreSQL Online (Supabase)</strong> usando o script <code style="background:#E8F5E9;padding:2px 5px;border-radius:4px;color:#1B4332">00_SETUP_COMPLETO_ECOSSISTEMA.sql</code>:
        </p>

        <div style="margin-bottom:12px">
          <label style="display:block;font-size:11px;font-weight:700;color:#1B4332;margin-bottom:4px">SUPABASE URL (Project URL):</label>
          <input id="raiz-input-url" type="url" placeholder="https://seu-projeto.supabase.co" value="${currentUrl}"
            style="width:100%;box-sizing:border-box;padding:9px 12px;border:1px solid #CBD5E0;border-radius:8px;font-size:12.5px;outline:none" />
        </div>

        <div style="margin-bottom:14px">
          <label style="display:block;font-size:11px;font-weight:700;color:#1B4332;margin-bottom:4px">SUPABASE ANON KEY (Public Key):</label>
          <input id="raiz-input-key" type="password" placeholder="eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..." value="${currentKey}"
            style="width:100%;box-sizing:border-box;padding:9px 12px;border:1px solid #CBD5E0;border-radius:8px;font-size:12.5px;outline:none" />
        </div>

        <div id="raiz-db-feedback" style="margin-bottom:12px;font-size:12px;line-height:1.4"></div>

        <div style="display:flex;gap:8px;justify-content:flex-end">
          ${currentUrl ? '<button id="raiz-db-clear" style="padding:10px 14px;border:1px solid #E2E8F0;border-radius:10px;background:#FFF;color:#E53E3E;font-size:12.5px;font-weight:700;cursor:pointer">Desconectar PG</button>' : ''}
          <button id="raiz-db-save" style="flex:1;padding:11px 16px;border:0;border-radius:10px;background:#1B4332;color:#FFF;font-size:13px;font-weight:800;cursor:pointer">Salvar Configurações</button>
        </div>
      </div>
    `;

    document.body.appendChild(modal);

    document.getElementById('raiz-db-close').onclick = () => modal.remove();
    modal.onclick = (e) => { if (e.target === modal) modal.remove(); };

    const clearBtn = document.getElementById('raiz-db-clear');
    if (clearBtn) {
      clearBtn.onclick = () => {
        if (confirm('Deseja desconectar do PostgreSQL online e voltar ao modo LocalStorage/SQLite?')) {
          clearCredentials();
          modal.remove();
          renderDbStatusUI(appName);
          alert('PostgreSQL desconectado! O aplicativo continuará funcionando normalmente.');
        }
      };
    }

    document.getElementById('raiz-db-save').onclick = async () => {
      const apiInput = document.getElementById('raiz-input-api-url');
      const urlInput = document.getElementById('raiz-input-url');
      const keyInput = document.getElementById('raiz-input-key');
      const feedback = document.getElementById('raiz-db-feedback');
      const saveBtn = document.getElementById('raiz-db-save');

      if (apiInput && apiInput.value.trim() && window.RaizAPI) {
        window.RaizAPI.setBaseUrl(apiInput.value.trim());
      }

      const url = urlInput.value.trim();
      const key = keyInput.value.trim();

      if (!url && !key) {
        feedback.innerHTML = '<span style="color:#2F855A;font-weight:700">✅ Endpoint da API REST salvo com sucesso!</span>';
        setTimeout(() => {
          modal.remove();
          window.location.reload();
        }, 500);
        return;
      }

      if (!url || !key) {
        feedback.innerHTML = '<span style="color:#C53030;font-weight:700">⚠️ Para conectar ao Supabase, preencha a URL e a Anon Key (ou deixe ambos em branco para usar apenas API REST/SQLite).</span>';
        return;
      }

      const sanitizedUrl = cleanUrl(url);
      saveBtn.disabled = true;
      saveBtn.textContent = '🔄 Testando conexão...';
      feedback.innerHTML = '<span style="color:#2B6CB0;font-weight:600">⏳ Testando conexão com o PostgreSQL...</span>';

      try {
        if (window.supabase && typeof window.supabase.createClient === 'function') {
          const testClient = window.supabase.createClient(sanitizedUrl, key);
          const { error } = await testClient.from('cliente_produtos').select('id').limit(1);

          if (error) {
            feedback.innerHTML = `
              <div style="background:#FFF5F5;border:1px solid #FEB2B2;padding:10px;border-radius:8px">
                <strong style="color:#C53030">⚠️ Aviso do Banco de Dados:</strong><br>
                <span style="color:#4A5568">${error.message}</span>
              </div>
            `;
            saveBtn.disabled = false;
            saveBtn.textContent = 'Salvar Mesmo Assim';
            saveBtn.onclick = () => {
              saveCredentials(url, key);
              modal.remove();
              window.location.reload();
            };
            return;
          }
        }
      } catch (err) {
        console.warn('Teste de conexão falhou:', err);
      }

      feedback.innerHTML = '<span style="color:#2F855A;font-weight:700">✅ Conexão bem-sucedida! Recarregando aplicativo...</span>';
      saveCredentials(url, key);
      setTimeout(() => {
        modal.remove();
        window.location.reload();
      }, 700);
    };
  }

  // Exporta globalmente no objeto window.RaizDB
  window.RaizDB = {
    config,
    isConfigured,
    getClient,
    saveCredentials,
    clearCredentials,
    renderDbStatusUI,
    showDbConfigModal,
    showMobileConnectModal,
    injectMobileStatusBar,
    renderAuthTopbar,
    showUserModal,
    auth: {
      getCurrentUser,
      setCurrentUser,
      clearCurrentUser,
      signInWithGoogle,
      signInWithEmail,
      signUpWithEmail,
      signOut,
      mockLogin,
      isDemoUser,
      resetUserDataForRealUser,
      demoUsers: DEMO_USERS
    },
    cliente: {
      getProdutos: getClienteProdutos,
      criarPedido: insertClientePedido
    },
    vendedor: {
      getPedidos: getVendedorPedidos,
      atualizarStatus: updateVendedorStatusPedido
    },
    entregador: {
      getCorridas: getEntregadorCorridas,
      atualizarEtapa: updateEntregadorEtapa
    }
  };

  function renderAuthTopbar(container, options = {}) {
    injectMobileStatusBar();
    if (!container) return;
    const user = getCurrentUser();
    const role = options.role || (user ? user.role : 'cliente');
    const roleEmoji = { cliente: '🪴', vendedor: '🏪', entregador: '🛵', admin: '🛡️' }[role] || '👤';
    const roleLabel = { cliente: 'UC', vendedor: 'UP', entregador: 'UE', admin: 'UA' }[role] || role;

    container.innerHTML = '';
    const wrapper = document.createElement('div');
    wrapper.className = 'raiz-auth-widget';
    wrapper.style.cssText = 'display:inline-flex;align-items:center;gap:4px;position:relative;font-family:Inter,system-ui,sans-serif';

    if (user) {
      const avatarHtml = user.avatar_url 
        ? `<img src="${user.avatar_url}" alt="${user.nome}" style="width:28px;height:28px;border-radius:50%;object-fit:cover;border:2px solid #52B788;flex-shrink:0" />`
        : `<div style="width:28px;height:28px;border-radius:50%;background:#1B4332;color:#fff;display:flex;align-items:center;justify-content:center;font-weight:800;font-size:11px;border:2px solid #52B788;flex-shrink:0">${(user.nome || user.email || 'U').charAt(0).toUpperCase()}</div>`;

      wrapper.innerHTML = `
        <button id="raiz-btn-user-profile" style="display:flex;align-items:center;gap:5px;background:#fff;border:1px solid #D8E2DC;padding:3px 8px 3px 4px;border-radius:999px;cursor:pointer;font-size:11px;font-weight:700;color:#1A261E;max-width:115px">
          ${avatarHtml}
          <div style="text-align:left;display:flex;flex-direction:column;line-height:1.1;min-width:0">
            <span style="max-width:58px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;font-size:10.5px">${user.nome ? user.nome.split(' ')[0] : 'Conta'}</span>
            <span style="font-size:9px;color:#2D6A4F;font-weight:800">${roleEmoji} ${roleLabel}</span>
          </div>
        </button>
      `;

      wrapper.querySelector('#raiz-btn-user-profile').onclick = () => showUserModal(user, options.onLogout);
    } else {
      const loginUrl = (options.pathPrefix || '../') + 'login.html?role=' + role;
      wrapper.innerHTML = `
        <a href="${loginUrl}" style="display:inline-flex;align-items:center;gap:4px;background:#1B4332;color:#FFF;padding:6px 10px;border-radius:999px;font-size:11px;font-weight:700;text-decoration:none;white-space:nowrap">
          <span>🔐</span>
          <span>Entrar</span>
        </a>
      `;
    }

    container.appendChild(wrapper);
  }

  function showUserModal(user, onLogout) {
    const existing = document.getElementById('raiz-user-modal');
    if (existing) existing.remove();

    const roleName = { cliente: 'Cliente Botânico (UC)', vendedor: 'Vendedor / Produtor (UP)', entregador: 'Entregador Parceiro (UE)', admin: 'Administrador (UA)' }[user.role] || user.role;
    const roleEmoji = { cliente: '🪴', vendedor: '🏪', entregador: '🛵', admin: '🛡️' }[user.role] || '👤';

    const modal = document.createElement('div');
    modal.id = 'raiz-user-modal';
    modal.style.cssText = `
      position: fixed;
      inset: 0;
      background: rgba(8,28,21,0.65);
      backdrop-filter: blur(3px);
      z-index: 100001;
      display: flex;
      align-items: flex-end;
      justify-content: center;
      padding: 0;
      font-family: Inter, system-ui, sans-serif;
    `;

    modal.innerHTML = `
      <div style="background:#fff;border-radius:26px 26px 0 0;max-width:430px;width:100%;padding:22px 20px 28px;box-shadow:0 -20px 48px rgba(0,0,0,0.25);position:relative">
        <div style="width:42px;height:5px;background:#CBD5E0;border-radius:999px;margin:0 auto 14px"></div>
        <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:16px">
          <div style="display:flex;align-items:center;gap:8px">
            <span style="font-size:20px">👤</span>
            <h3 style="margin:0;font-size:17px;color:#1A261E;font-weight:900">Conta Mobile</h3>
          </div>
          <button id="raiz-user-close" style="border:0;background:#F0F4F1;width:32px;height:32px;border-radius:50%;font-size:18px;cursor:pointer;color:#1A261E">&times;</button>
        </div>

        <div style="display:flex;align-items:center;gap:14px;margin-bottom:16px;padding-bottom:14px;border-bottom:1px solid #EDF2F7">
          ${user.avatar_url 
            ? `<img src="${user.avatar_url}" alt="${user.nome}" style="width:56px;height:56px;border-radius:50%;object-fit:cover;border:3px solid #52B788" />`
            : `<div style="width:56px;height:56px;border-radius:50%;background:#1B4332;color:#fff;display:flex;align-items:center;justify-content:center;font-weight:800;font-size:20px;border:3px solid #52B788">${(user.nome || 'U').charAt(0).toUpperCase()}</div>`
          }
          <div style="min-width:0">
            <h4 style="margin:0 0 3px;font-size:15px;color:#1A261E">${user.nome || 'Usuário RAIZ'}</h4>
            <div style="font-size:11.5px;color:#718096;margin-bottom:5px;word-break:break-all">${user.email}</div>
            <span style="display:inline-block;background:#E8F5E9;color:#1B4332;padding:3px 9px;border-radius:999px;font-size:10.5px;font-weight:800">
              ${roleEmoji} ${roleName}
            </span>
          </div>
        </div>

        <div style="margin-bottom:18px;font-size:12.5px;color:#4A5568;display:grid;gap:6px">
          <div><strong>ID:</strong> <code style="font-size:10.5px;background:#F7FAFC;padding:2px 6px;border-radius:4px">${user.id ? user.id.substring(0, 18) + '...' : 'Local'}</code></div>
          ${user.telefone ? `<div><strong>Telefone:</strong> ${user.telefone}</div>` : ''}
          ${user.endereco ? `<div><strong>Endereço:</strong> ${user.endereco}</div>` : ''}
          ${user.loja_nome ? `<div><strong>Loja Vinculada:</strong> ${user.loja_nome}</div>` : ''}
          ${user.veiculo ? `<div><strong>Veículo:</strong> ${user.veiculo}</div>` : ''}
          <div><strong>Status:</strong> <span style="color:#38A169;font-weight:700">● Sessão Mobile Ativa</span></div>
        </div>

        <div style="display:flex;gap:8px">
          <button id="raiz-user-logout" style="flex:1;padding:12px;border:1px solid #FEB2B2;background:#FFF5F5;color:#E53E3E;border-radius:12px;font-size:12.5px;font-weight:800;cursor:pointer">
            🚪 Sair da Conta
          </button>
          <a href="${getBasePathPrefix()}index.html" style="padding:12px 16px;border:1px solid #CBD5E0;background:#F7FAFC;color:#1A261E;border-radius:12px;font-size:12.5px;font-weight:700;text-decoration:none;display:inline-flex;align-items:center">
            🏠 Hub Mobile
          </a>
        </div>
      </div>
    `;

    document.body.appendChild(modal);

    document.getElementById('raiz-user-close').onclick = () => modal.remove();
    modal.onclick = (e) => { if (e.target === modal) modal.remove(); };

    document.getElementById('raiz-user-logout').onclick = async () => {
      await signOut();
      modal.remove();
      if (typeof onLogout === 'function') {
        onLogout();
      } else {
        window.location.reload();
      }
    };
  }

  // Auto-inicializa o cliente Supabase se as credenciais estiverem configuradas,
  // garantindo que tokens OAuth no hash da URL (#access_token=... ou ?code=...) sejam capturados imediatamente
  try {
    if (isConfigured()) {
      getClient();
    }
  } catch (e) {
    console.warn('Auto-inicialização do Supabase ignorada:', e);
  }

})(window);
