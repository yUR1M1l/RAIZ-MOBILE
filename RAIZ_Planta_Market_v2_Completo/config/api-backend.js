/**
 * RAIZ — Conector Oficial REST API Backend (Python FastAPI & Spring Boot) — v5.0 Consolidado
 * Permite que os 4 Web Apps / PWAs (Cliente UC, Vendedor UP, Entregador UE e Administrador UA)
 * se comuniquem diretamente com a API REST na porta 8000 (Python FastAPI) ou 8080 (Spring Boot),
 * com envio automático de Token Bearer e cabeçalho X-User-Role para validação RBAC.
 */

(function (window) {
  const STORAGE_KEY_API_URL = 'raiz_api_backend_url';
  const STORAGE_KEY_TOKEN = 'raiz_api_access_token';

  const detectedHost = (window.location && window.location.hostname && window.location.hostname !== '')
    ? window.location.hostname
    : 'localhost';
  const defaultUrl = localStorage.getItem(STORAGE_KEY_API_URL) || `http://${detectedHost}:8000`;

  const RaizAPI = {
    baseUrl: defaultUrl,
    isOnline: false,

    setBaseUrl(url) {
      this.baseUrl = url.replace(/\/$/, '');
      localStorage.setItem(STORAGE_KEY_API_URL, this.baseUrl);
      console.log('📡 [RAIZ API] Endpoint configurado para:', this.baseUrl);
    },

    getToken() {
      return localStorage.getItem(STORAGE_KEY_TOKEN) || '';
    },

    setToken(token) {
      if (token) {
        localStorage.setItem(STORAGE_KEY_TOKEN, token);
      } else {
        localStorage.removeItem(STORAGE_KEY_TOKEN);
      }
    },

    getCurrentRole() {
      try {
        const u = JSON.parse(localStorage.getItem('raiz_current_user') || 'null');
        return u && u.role ? u.role : '';
      } catch (e) {
        return '';
      }
    },

    async checkHealth() {
      try {
        const res = await fetch(`${this.baseUrl}/`, { method: 'GET' });
        this.isOnline = res.ok;
        return this.isOnline;
      } catch (e) {
        this.isOnline = false;
        return false;
      }
    },

    async request(endpoint, options = {}) {
      const url = `${this.baseUrl}${endpoint}`;
      const token = options.token !== undefined ? options.token : this.getToken();
      const role = options.role !== undefined ? options.role : this.getCurrentRole();

      const defaultHeaders = {
        'Content-Type': 'application/json',
        'Accept': 'application/json'
      };

      if (token) {
        defaultHeaders['Authorization'] = token.startsWith('Bearer ') ? token : `Bearer ${token}`;
      }
      if (role) {
        defaultHeaders['X-User-Role'] = role;
      }

      const config = {
        ...options,
        headers: {
          ...defaultHeaders,
          ...options.headers
        }
      };

      try {
        const response = await fetch(url, config);
        this.isOnline = true;
        if (!response.ok) {
          const errData = await response.json().catch(() => ({}));
          const error = new Error(errData.detail || errData.message || `Erro HTTP ${response.status}`);
          error.status = response.status;
          error.detail = errData.detail || errData.message;
          throw error;
        }
        return await response.json();
      } catch (error) {
        if (!error.status) {
          this.isOnline = false;
        }
        console.warn(`[RAIZ API] Chamada a ${url}:`, error.message);
        throw error;
      }
    },

    // 1. MÓDULO AUTENTICAÇÃO E RBAC (UC, UP, UE, UA)
    auth: {
      async login(email, password) {
        const res = await RaizAPI.request('/api/auth/login', {
          method: 'POST',
          body: JSON.stringify({ email, password })
        });
        if (res && res.access_token) {
          RaizAPI.setToken(res.access_token);
        }
        return res;
      },
      async register(userData) {
        return RaizAPI.request('/api/auth/register', {
          method: 'POST',
          body: JSON.stringify(userData)
        });
      },
      async getDemoUser(role) {
        return RaizAPI.request(`/api/auth/demo/${role}`);
      },
      async getMe(userId) {
        return RaizAPI.request(userId ? `/api/auth/me?user_id=${userId}` : '/api/auth/me');
      },
      async verificarProtegido(customToken) {
        return RaizAPI.request('/api/auth/protegido', {
          token: customToken
        });
      },
      async verificarPermissao(recurso, customRole, customToken) {
        const qs = `?recurso=${encodeURIComponent(recurso)}${customRole ? `&role=${encodeURIComponent(customRole)}` : ''}`;
        return RaizAPI.request(`/api/auth/verificar-permissao${qs}`, {
          role: customRole,
          token: customToken
        });
      },
      async getMatrizRbac() {
        return RaizAPI.request('/api/auth/matriz-rbac');
      }
    },

    // 2. MÓDULO CLIENTE (UC)
    cliente: {
      async getProdutos(categoria, q) {
        let qs = [];
        if (categoria && categoria !== 'todos') qs.push(`categoria=${encodeURIComponent(categoria)}`);
        if (q) qs.push(`q=${encodeURIComponent(q)}`);
        const query = qs.length ? `?${qs.join('&')}` : '';
        return RaizAPI.request(`/api/cliente/produtos${query}`);
      },
      async getProduto(id) {
        return RaizAPI.request(`/api/cliente/produtos/${id}`);
      },
      async getFavoritos(clienteId) {
        return RaizAPI.request(clienteId ? `/api/cliente/favoritos?cliente_id=${clienteId}` : '/api/cliente/favoritos');
      },
      async toggleFavorito(produtoId, clienteId) {
        return RaizAPI.request(clienteId ? `/api/cliente/favoritos/${produtoId}?cliente_id=${clienteId}` : `/api/cliente/favoritos/${produtoId}`, {
          method: 'POST'
        });
      },
      async getCarrinho(clienteId) {
        return RaizAPI.request(clienteId ? `/api/cliente/carrinho?cliente_id=${clienteId}` : '/api/cliente/carrinho');
      },
      async addCarrinho(produtoId, quantidade = 1, clienteId) {
        return RaizAPI.request(clienteId ? `/api/cliente/carrinho?cliente_id=${clienteId}` : '/api/cliente/carrinho', {
          method: 'POST',
          body: JSON.stringify({ produto_id: produtoId, quantidade })
        });
      },
      async updateCarrinho(itemId, quantidade) {
        return RaizAPI.request(`/api/cliente/carrinho/${itemId}`, {
          method: 'PUT',
          body: JSON.stringify({ quantidade })
        });
      },
      async deleteCarrinhoItem(itemId) {
        return RaizAPI.request(`/api/cliente/carrinho/${itemId}`, {
          method: 'DELETE'
        });
      },
      async clearCarrinho(clienteId) {
        return RaizAPI.request(clienteId ? `/api/cliente/carrinho?cliente_id=${clienteId}` : '/api/cliente/carrinho', {
          method: 'DELETE'
        });
      },
      async criarPedido(pedido) {
        return RaizAPI.request('/api/cliente/pedidos', {
          method: 'POST',
          body: JSON.stringify(pedido)
        });
      },
      async getPedidos(clienteId) {
        return RaizAPI.request(clienteId ? `/api/cliente/pedidos?cliente_id=${clienteId}` : '/api/cliente/pedidos');
      },
      async getPedido(id) {
        return RaizAPI.request(`/api/cliente/pedidos/${id}`);
      },
      async avaliarPedido(id, nota, comentario) {
        return RaizAPI.request(`/api/cliente/pedidos/${id}/avaliar`, {
          method: 'POST',
          body: JSON.stringify({ nota, comentario })
        });
      }
    },

    // 3. MÓDULO VENDEDOR / PRODUTOR (UP)
    vendedor: {
      async getLoja() {
        return RaizAPI.request('/api/vendedor/loja', { role: 'vendedor' });
      },
      async updateLoja(dados) {
        return RaizAPI.request('/api/vendedor/loja', {
          method: 'PUT',
          role: 'vendedor',
          body: JSON.stringify(dados)
        });
      },
      async getProdutos() {
        return RaizAPI.request('/api/vendedor/produtos', { role: 'vendedor' });
      },
      async criarProduto(prod) {
        return RaizAPI.request('/api/vendedor/produtos', {
          method: 'POST',
          role: 'vendedor',
          body: JSON.stringify(prod)
        });
      },
      async updateProduto(id, prod) {
        return RaizAPI.request(`/api/vendedor/produtos/${id}`, {
          method: 'PUT',
          role: 'vendedor',
          body: JSON.stringify(prod)
        });
      },
      async toggleStatusProduto(id) {
        return RaizAPI.request(`/api/vendedor/produtos/${id}/status`, {
          method: 'PATCH',
          role: 'vendedor'
        });
      },
      async deleteProduto(id) {
        return RaizAPI.request(`/api/vendedor/produtos/${id}`, {
          method: 'DELETE',
          role: 'vendedor'
        });
      },
      async getPedidos(status) {
        return RaizAPI.request(status ? `/api/vendedor/pedidos?status=${encodeURIComponent(status)}` : '/api/vendedor/pedidos', {
          role: 'vendedor'
        });
      },
      async updateStatusPedido(id, novoStatus) {
        return RaizAPI.request(`/api/vendedor/pedidos/${id}/status`, {
          method: 'PATCH',
          role: 'vendedor',
          body: JSON.stringify({ status: novoStatus })
        });
      },
      async getEstatisticas() {
        return RaizAPI.request('/api/vendedor/estatisticas', { role: 'vendedor' });
      }
    },

    // 4. MÓDULO ENTREGADOR PARCEIRO (UE)
    entregador: {
      async getPerfil() {
        return RaizAPI.request('/api/entregador/perfil', { role: 'entregador' });
      },
      async toggleStatusOnline(online) {
        return RaizAPI.request('/api/entregador/perfil/status', {
          method: 'PATCH',
          role: 'entregador',
          body: JSON.stringify({ online })
        });
      },
      async getCorridas(status) {
        return RaizAPI.request(status ? `/api/entregador/corridas?status=${encodeURIComponent(status)}` : '/api/entregador/corridas', {
          role: 'entregador'
        });
      },
      async getCorrida(id) {
        return RaizAPI.request(`/api/entregador/corridas/${id}`, { role: 'entregador' });
      },
      async aceitarCorrida(id) {
        return RaizAPI.request(`/api/entregador/corridas/${id}/aceitar`, {
          method: 'POST',
          role: 'entregador'
        });
      },
      async atualizarEtapa(id, { etapa, status, checklistVaso, checklistFolhagem, checklistEntrega }) {
        return RaizAPI.request(`/api/entregador/corridas/${id}/etapa`, {
          method: 'PATCH',
          role: 'entregador',
          body: JSON.stringify({
            etapa_atual: etapa,
            status,
            checklist_vaso_ok: checklistVaso,
            checklist_folhagem_ok: checklistFolhagem,
            checklist_entrega_ok: checklistEntrega
          })
        });
      },
      async getCarteira() {
        return RaizAPI.request('/api/entregador/carteira', { role: 'entregador' });
      },
      async sacarPix(valor, chavePix) {
        return RaizAPI.request('/api/entregador/carteira/saque', {
          method: 'POST',
          role: 'entregador',
          body: JSON.stringify({ valor, chave_pix: chavePix })
        });
      },
      async getHistorico() {
        return RaizAPI.request('/api/entregador/historico', { role: 'entregador' });
      }
    },

    // 5. MÓDULO ADMINISTRADOR (UA) — DASHBOARD, GOVERNANÇA, CRUDS E AUDITORIA RBAC
    admin: {
      async getDashboard() {
        return RaizAPI.request('/api/admin/dashboard', { role: 'admin' });
      },
      async getUsuarios(roleFilter) {
        const qs = roleFilter && roleFilter !== 'todos' ? `?role=${encodeURIComponent(roleFilter)}` : '';
        return RaizAPI.request(`/api/admin/usuarios${qs}`, { role: 'admin' });
      },
      async criarUsuario(userData) {
        return RaizAPI.request('/api/admin/usuarios', {
          method: 'POST',
          role: 'admin',
          body: JSON.stringify(userData)
        });
      },
      async atualizarUsuario(userId, userData) {
        return RaizAPI.request(`/api/admin/usuarios/${userId}`, {
          method: 'PUT',
          role: 'admin',
          body: JSON.stringify(userData)
        });
      },
      async removerUsuario(userId) {
        return RaizAPI.request(`/api/admin/usuarios/${userId}`, {
          method: 'DELETE',
          role: 'admin'
        });
      },
      async getProdutosModeracao() {
        return RaizAPI.request('/api/admin/produtos', { role: 'admin' });
      },
      async moderarProduto(prodId) {
        return RaizAPI.request(`/api/admin/produtos/${prodId}/moderar`, {
          method: 'PATCH',
          role: 'admin'
        });
      },
      async getDisputas(statusFilter) {
        const qs = statusFilter && statusFilter !== 'todas' ? `?status=${encodeURIComponent(statusFilter)}` : '';
        return RaizAPI.request(`/api/admin/disputas${qs}`, { role: 'admin' });
      },
      async criarDisputa(disputaData) {
        return RaizAPI.request('/api/admin/disputas', {
          method: 'POST',
          role: 'admin',
          body: JSON.stringify(disputaData)
        });
      },
      async atualizarDisputa(disputaId, disputaData) {
        return RaizAPI.request(`/api/admin/disputas/${disputaId}`, {
          method: 'PUT',
          role: 'admin',
          body: JSON.stringify(disputaData)
        });
      },
      async excluirDisputa(disputaId) {
        return RaizAPI.request(`/api/admin/disputas/${disputaId}`, {
          method: 'DELETE',
          role: 'admin'
        });
      },
      async getLogsSeguranca() {
        return RaizAPI.request('/api/admin/logs-seguranca', { role: 'admin' });
      }
    }
  };

  window.RaizAPI = RaizAPI;
})(window);
